class_name HarborZone
extends RefCounted
## Zone portuaire (1.5.1) : rectangles tracés par le joueur (Zones › Port), extensible ; au moins 20 % d'eau
## et au plus 50 × 50 cases à terre (data/naval.json › harbor_zone). Les bâtiments et ateliers du port
## (tag « harbor » : chantier naval, voilerie, corderie, bitte, grue, table des cartes, bureau du capitaine)
## ne se posent que dedans ; la pièce Capitainerie n'ouvre le port que si elle y est.

var world: VoxelWorld
var nav: WaterNav
var cols: Dictionary = {}  # Vector2i (colonne x, z) -> true
var version: int = 0


func _init(w: VoxelWorld, n: WaterNav) -> void:
	world = w
	nav = n


static func cfg() -> Dictionary:
	return ShipDesign.cfg().get("harbor_zone", {})


## Part d'eau d'un rectangle de colonnes (0..1).
func water_share(rect: Array) -> float:
	if rect.is_empty():
		return 0.0
	var n := 0
	for c: Vector2i in rect:
		if nav.water_y(c) >= 0:
			n += 1
	return float(n) / float(rect.size())


## Ajoute le rectangle a–b (colonnes) : la zone s'agrandit. Le rectangle doit toucher la zone existante ;
## la zone entière doit garder au moins « min_water » d'eau et sa partie à terre tenir dans land_max × land_max.
## Renvoie "" si c'est bon, sinon la raison (en français).
func add_rect(a: Vector2i, b: Vector2i) -> String:
	var rect := []
	for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
		for z in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			if x >= 0 and z >= 0 and x < world.size.x and z < world.size.z:
				rect.append(Vector2i(x, z))
	if not cols.is_empty() and not rect.any(_touches):
		return "Agrandissez la zone portuaire en partant d'elle (le rectangle doit la toucher)."
	var all := cols.duplicate()
	for c: Vector2i in rect:
		all[c] = true
	var why := check(all.keys())
	if why != "":
		return why
	cols = all
	version += 1
	return ""


## Règles de la zone entière : "" si elle est valable, sinon la raison.
func check(list: Array) -> String:
	var cfg_z := cfg()
	var share := water_share(list)
	if share < float(cfg_z.get("min_water", 0.2)):
		return (
			"Au moins %d %% de la zone doit être sur l'eau (%d %% ici)."
			% [roundi(float(cfg_z.get("min_water", 0.2)) * 100.0), roundi(share * 100.0)]
		)
	var lo := Vector2i(1 << 30, 1 << 30)
	var hi := Vector2i(-1, -1)
	for c: Vector2i in list:
		if nav.water_y(c) < 0:
			lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
			hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	var m := int(cfg_z.get("land_max", 50))
	if hi.x >= 0 and (hi.x - lo.x + 1 > m or hi.y - lo.y + 1 > m):
		return (
			"À terre, la zone portuaire tient dans %d × %d cases au plus (%d × %d ici)."
			% [m, m, hi.x - lo.x + 1, hi.y - lo.y + 1]
		)
	return ""


func _touches(c: Vector2i) -> bool:
	for d: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if cols.has(c + d):
			return true
	return false


func remove_rect(a: Vector2i, b: Vector2i) -> int:
	var n := 0
	for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
		for z in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			if cols.erase(Vector2i(x, z)):
				n += 1
	version += 1
	return n


func has_cell(c: Vector3i) -> bool:
	return cols.has(Vector2i(c.x, c.z))


## Un objet du port (tag « harbor ») peut-il être posé ici ? Toute son emprise doit être dans la zone.
func allows(kind: String, cell: Vector3i, rot: int = 0) -> bool:
	if not Structures.def(kind).get("tags", []).has("harbor"):
		return true
	var dm := Structures.dims({"kind": kind, "rot": rot})
	for x in dm.x:
		for z in dm.z:
			if not cols.has(Vector2i(cell.x + x, cell.z + z)):
				return false
	return true


func to_dict() -> Array:
	var out := []
	for c: Vector2i in cols:
		out.append([c.x, c.y])
	return out


func from_dict(a: Array) -> void:
	cols.clear()
	for e: Array in a:
		cols[Vector2i(int(e[0]), int(e[1]))] = true
	version += 1
