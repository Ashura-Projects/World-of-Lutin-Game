class_name Fauna
extends RefCounted
## Animaux : gibier (cerf, sanglier) et, au J7, prédateurs (loup, ours). Déplacements simples sur la grille.

signal animal_added(a: Dictionary)
signal animal_removed(id: int)

var world: VoxelWorld
var animals: Array[Dictionary] = []
var next_id: int = 1
var _defs: Dictionary = {}
## Champs en plus sauvegardés (orcs, soldats ennemis, villageois des voisins).
const EXTRA_KEYS := [
	"camp",
	"raid",
	"home",
	"goal",
	"faction",
	"roam",
	"faith",
	"npc_id",
	"name",
	"owned",
	"rider",
	"hungry",
	"target_faction",
	"npc_job",
	"battle"
]


func _init(w: VoxelWorld) -> void:
	world = w
	for a: Dictionary in DataRegistry.get_table("animals").get("animals", []):
		_defs[a["id"]] = a


## Ajoute une sorte créée par un système (villageois et soldats des factions voisines).
func register_def(kind: String, d: Dictionary) -> void:
	_defs[kind] = d


func def(kind: String) -> Dictionary:
	return _defs.get(kind, {})


## Peuple la carte selon data/animals.json (densité pour 1000 cases), loin du point de départ.
func populate(kinds: Array, avoid: Vector3i, avoid_radius: float = 20.0) -> void:
	var area := world.size.x * world.size.z
	for kind: String in kinds:
		var d := def(kind)
		var mult := float(GameSetup.size_def().get("fauna_mult", 1.0)) if area > 70000 else 1.0
		var groups := maxi(1, int(area / 1000.0 * float(d.get("per_1000", 1)) / 3.0 * mult))
		for _g in groups:
			var c := Vector3i(Rng.randi_range(4, world.size.x - 5), 0, Rng.randi_range(4, world.size.z - 5))
			if Vector2(c.x - avoid.x, c.z - avoid.z).length() < avoid_radius:
				continue
			var herd: Array = d.get("herd", d.get("pack", [1, 1]))
			for _i in Rng.randi_range(int(herd[0]), int(herd[1])):
				var p := Pathfinder.snap(
					world,
					Vector3i(c.x + Rng.randi_range(-2, 2), world.surface_y(c.x, c.z), c.z + Rng.randi_range(-2, 2))
				)
				if p.y >= 0:
					spawn(kind, p)


func spawn(kind: String, p: Vector3i) -> Dictionary:
	var d := def(kind)
	var a := {
		"id": next_id,
		"kind": kind,
		"cell": p,
		"pos": Vector3(p) + Vector3(0.5, 0, 0.5),
		"hp": float(d.get("hp", 30)),
		"path": [],
		"path_i": 0,
		"wait": 0,
		"target": -1
	}
	next_id += 1
	animals.append(a)
	animal_added.emit(a)
	return a


func find(id: int) -> Dictionary:
	for a in animals:
		if a["id"] == id:
			return a
	return {}


## Dégâts ; renvoie true si l'animal meurt (il est alors retiré).
func damage(id: int, amount: float) -> bool:
	var a := find(id)
	if a.is_empty():
		return false
	a["hp"] = float(a["hp"]) - amount
	if float(a["hp"]) <= 0.0:
		animals.erase(a)
		animal_removed.emit(id)
		return true
	return false


func tick(colony_cells: Array) -> void:
	var tps := float(GameClock.ticks_per_second())
	var searches := 4  # nouveaux trajets max par tick (performance)
	for a in animals:
		var d := def(a["kind"])
		if a["wait"] > 0:
			a["wait"] -= 1
		var path: Array = a["path"]
		if a["path_i"] < path.size():
			var target := Vector3(path[a["path_i"]]) + Vector3(0.5, 0, 0.5)
			var step := float(d.get("speed", 1.2)) / tps
			var to: Vector3 = target - a["pos"]
			if to.length() <= step:
				a["pos"] = target
				a["cell"] = path[a["path_i"]]
				a["path_i"] += 1
			else:
				a["pos"] += to.normalized() * step
			continue
		if a["wait"] > 0 or int(a.get("prey", -1)) != -1 or searches <= 0 or a.get("raid", false):
			continue  # un prédateur en chasse suit sa proie (Combat) ; les raids sont menés par Orcs / Rivals
		searches -= 1
		# fuite si un lutin approche (cerf), sinon errance (autour de son camp ou village s'il en a un)
		var flee := float(d.get("flee_radius", 0))
		var dest: Vector3i = a["cell"] + Vector3i(Rng.randi_range(-6, 6), 0, Rng.randi_range(-6, 6))
		if a.has("home"):
			var r := int(a.get("roam", 8))
			dest = a["home"] + Vector3i(Rng.randi_range(-r, r), 0, Rng.randi_range(-r, r))
		for c: Vector3i in colony_cells:
			if flee > 0 and not a.get("owned", false) and Vector3(c).distance_to(Vector3(a["cell"])) < flee:
				var away: Vector3i = a["cell"] - c
				dest = a["cell"] + Vector3i(signi(away.x) * 8, 0, signi(away.z) * 8)
				break
		# 1.5 : balade vers le but sans recherche de chemin (beaucoup moins coûteux avec de nombreux animaux)
		var cell: Vector3i = a["cell"]
		a["path"] = Pathfinder.stroll(
			world, cell, Vector3i(dest.x, 0, dest.z), maxi(absi(dest.x - cell.x), absi(dest.z - cell.z)) + 2
		)
		a["path_i"] = 1
		a["wait"] = Rng.randi_range(2, 8) * GameClock.ticks_per_second()


func to_dict() -> Dictionary:
	var out := []
	for a in animals:
		var c: Vector3i = a["cell"]
		var e := {"id": a["id"], "kind": a["kind"], "cell": [c.x, c.y, c.z], "hp": a["hp"]}
		for k: String in EXTRA_KEYS:
			if a.has(k):
				var v: Variant = a[k]
				e[k] = [v.x, v.y, v.z] if v is Vector3i else v
		out.append(e)
	return {"animals": out, "next_id": next_id}


func from_dict(d: Dictionary) -> void:
	for a in animals:
		animal_removed.emit(a["id"])
	animals.clear()
	for e: Dictionary in d.get("animals", []):
		var c: Array = e["cell"]
		var a := spawn(e["kind"], Vector3i(int(c[0]), int(c[1]), int(c[2])))
		a["id"] = int(e["id"])
		a["hp"] = float(e["hp"])
		for k: String in EXTRA_KEYS:
			if e.has(k):
				var v: Variant = e[k]
				a[k] = Vector3i(int(v[0]), int(v[1]), int(v[2])) if k in ["home", "goal"] else v
				if v is float and k in ["camp", "npc_id", "roam", "rider", "hungry"]:
					a[k] = int(v)
	next_id = int(d.get("next_id", next_id))
