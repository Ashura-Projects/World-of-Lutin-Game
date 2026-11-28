class_name Rowboats
extends RefCounted
## Barques à rames (1.5) : 4 lutins au plus. Un navire en emporte selon sa taille (1, puis 1 de plus tous les 10
## blocs) ; on les met à l'eau pour descendre à terre ou pour aller chercher l'équipage resté sur la rive, puis elles
## rejoignent le navire et y sont hissées. On peut aussi en construire au chantier naval pour se déplacer ou pêcher :
## les pêcheurs à bord remplissent la barque au-dessus d'un banc de poissons.
## Une barque est un navire comme les autres (Ships) avec un plan « boat » ; ses 4 places sont le poste « rower ».


static func cfg() -> Dictionary:
	return ShipDesign.cfg().get("rowboat", {})


static func design() -> Dictionary:
	return {
		"name": "Barque",
		"preset": "rowboat",
		"boat": true,
		"role": "trade",
		"length": 3,
		"height": 1,
		"masts": 0,
		"sails": "square",
		"cannons": 0,
		"hatches": 0,
		"rooms": 0,
		"hammocks": int(cfg().get("seats", 4)) - 1,
		"chests": 1,
		"bowsprit": false,
		"nets": false,
		"crows_nest": false
	}


static func is_boat(sh: Dictionary) -> bool:
	return sh["design"].get("boat", false)


## Barques emportées par un navire selon sa longueur.
static func carried(d: Dictionary) -> int:
	if d.get("boat", false):
		return 0
	return 1 + int(d["length"]) / int(cfg().get("boats_per_length", 10))


## Barques encore à bord (hissées).
static func aboard(sh: Dictionary) -> int:
	return int(sh.get("boats", carried(sh["design"])))


## Met une barque à l'eau à côté du navire ; jusqu'à `crew` marins à bord y descendent. Renvoie l'id ou un message.
static func launch(ships: Ships, sh: Dictionary, crew: int = 0) -> Variant:
	if aboard(sh) <= 0:
		return "Plus de barque à bord de %s." % sh["name"]
	var c := ships.col_of(sh)
	var off := Vector2(ShipDesign.width(sh["design"]) * 0.5 + 2.0, 0).rotated(-float(sh["yaw"]))
	var spot := ships.nav.nearest_water(c + Vector2i(roundi(off.x), roundi(off.y)), 6, 0)
	if spot.x < 0:
		return "Pas de place sur l'eau pour la barque."
	sh["boats"] = aboard(sh) - 1
	var d := design()
	d["name"] = "Barque de %s" % sh["name"]
	var id := ships.add_ship(d, spot, sh["owner"])
	var b: Dictionary = ships.ships[id]
	b["parent"] = int(sh["id"])
	b["docked"] = false
	var moved := 0
	for l in ShipCrew.aboard(ships, sh):
		if moved >= mini(crew, int(cfg().get("seats", 4))):
			break
		if sh["crew"][l.id] in ["captain", "helmsman"] and ShipCrew.aboard(ships, sh).size() > 2:
			continue  # le capitaine et le timonier restent si possible
		b["crew"][l.id] = "rower"
		l.ship_id = id
		moved += 1
	ships.changed.emit()
	return id


## Construire une barque au chantier naval (petite : faite tout de suite si les matériaux sont là).
static func build_at(ships: Ships, yard_id: int, free: bool = false) -> Variant:
	var yard: Dictionary = ships.sim.structures.items.get(yard_id, {})
	if yard.is_empty():
		return "Il faut un chantier naval."
	var cost: Dictionary = cfg().get("cost", {})
	var st := ships.sim.colony.stock
	if not free:
		for k: String in cost:
			if st.count(k) < int(cost[k]):
				return "Il faut %d %s." % [int(cost[k]), str(Stockpile._resource(k).get("name", k)).to_lower()]
	var yc: Vector3i = yard["cell"]
	var spot := ships.nav.nearest_water(Vector2i(yc.x + 1, yc.z + 1), 10, 0)
	if spot.x < 0:
		return "Le chantier doit être au bord de l'eau."
	if not free:
		for k: String in cost:
			st.take(k, int(cost[k]))
	var id := ships.add_ship(design(), spot, "player")
	ships.changed.emit()
	return id


## Les marins du navire restés à terre montent dans la barque (4 au plus) ; elle doit être à quai.
static func take_shore_crew(ships: Ships, b: Dictionary) -> int:
	var parent: Dictionary = ships.ships.get(int(b.get("parent", -1)), {})
	if parent.is_empty():
		return 0
	b.erase("shore_leave")
	var n := 0
	for k: int in parent["crew"]:
		if b["crew"].size() >= ShipCrew.capacity(b):
			break
		var l := ships.sim.colony.find_lutin(k)
		if l != null and l.ship_id < 0:
			b["crew"][l.id] = "rower"
			n += 1
	return n


## Chaque seconde : rejoindre le navire (hissée à bord, les passagers montent) ou pêcher au-dessus d'un banc.
static func tick_second(ships: Ships, b: Dictionary) -> void:
	var o: Dictionary = b["order"]
	if o.get("kind", "") == "join":
		var ship: Dictionary = ships.ships.get(int(o.get("target", -1)), {})
		if ship.is_empty():
			b["order"] = {"kind": "anchor"}
			return
		var p: Vector3 = b["pos"]
		var sp: Vector3 = ship["pos"]
		var reach := ShipDesign.width(ship["design"]) * 0.5 + float(cfg().get("join_radius", 3))
		if Vector2(p.x - sp.x, p.z - sp.z).length() <= reach:
			join(ships, b, ship)
		elif (
			b["path"].is_empty()
			and GameClock.tick_index % (GameClock.ticks_per_second() * 3) < GameClock.ticks_per_second()
		):
			ships._route(b, ships.col_of(ship))
		return
	_fish(ships, b)


## Les passagers passent sur le navire (à leur poste, ou matelots) et la barque est hissée.
static func join(ships: Ships, b: Dictionary, ship: Dictionary) -> void:
	for l in ShipCrew.aboard(ships, b):
		b["crew"].erase(l.id)
		if not ship["crew"].has(l.id):
			if ship["crew"].size() >= ShipCrew.capacity(ship):
				ShipCrew.disembark(ships, b, l)
				continue
			ship["crew"][l.id] = "sailor"
		l.ship_id = int(ship["id"])
	if aboard(ship) < carried(ship["design"]):
		ship["boats"] = aboard(ship) + 1
	if ship["owner"] == "player":
		EventBus.alert.emit("info", "La barque est hissée à bord de %s." % ship["name"])
	ships.remove_ship(int(b["id"]))


## Les pêcheurs (ou n'importe qui, moitié moins vite) prennent du poisson au banc tout proche.
static func _fish(ships: Ships, b: Dictionary) -> void:
	var fc := FishSchools.cfg()
	var every := float(fc.get("catch_every_s", 6))
	var t := float(b.get("fish_t", 0.0))
	for l in ShipCrew.aboard(ships, b):
		t += 1.0 if l.job == "fisher" else 0.5
		t += 0.05 * l.job_level("fisher")
	if t < every:
		b["fish_t"] = t
		return
	b["fish_t"] = 0.0
	var kind := ships.fish.catch_near(ships.col_of(b), float(cfg().get("fish_radius", 4)))
	if kind == "":
		return
	ships.add_cargo(b, {kind: 1})
	for l in ShipCrew.aboard(ships, b):
		if l.job == "fisher":
			l.add_xp(float(fc.get("skill_xp", 4)), 100.0)
