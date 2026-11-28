class_name FishSchools
extends RefCounted
## Bancs de poissons (1.5) : saumons près des rives et dans les fleuves, morues et harengs au large. Un pêcheur sur
## la rive pêche le banc tout proche ; en barque, les pêcheurs vont sur le banc et remplissent la barque. Les
## bancs se repeuplent chaque jour et dérivent un peu. Valeurs : data/naval.json › fish.

var ships: Ships
var schools: Array = []  # {"id", "kind", "col": Vector2i, "stock", "max"}
var next_id: int = 1


func _init(s: Ships) -> void:
	ships = s


static func cfg() -> Dictionary:
	return ShipDesign.cfg().get("fish", {})


static func kind_name(k: String) -> String:
	return str(cfg().get("kinds", {}).get(k, {}).get("name", k))


## Nouvelle partie : bancs répartis sur l'eau (selon la quantité d'eau de la carte).
func setup_new() -> void:
	schools.clear()
	var w := ships.sim.world
	var nav := ships.nav
	var water := 0
	for x in range(0, w.size.x, 8):
		for z in range(0, w.size.z, 8):
			if nav.water_y(Vector2i(x, z)) >= 0:
				water += 64
	var want := mini(int(cfg().get("max", 40)), ceili(water / 10000.0 * float(cfg().get("per_10000_water", 6))))
	for i in want * 8:
		if schools.size() >= want:
			break
		var c := Vector2i(Rng.randi_range(4, w.size.x - 5), Rng.randi_range(4, w.size.z - 5))
		if nav.water_y(c) < 0:
			continue
		var open := nav.fits(c, 4)
		var kind := "salmon"
		if open:
			kind = "cod" if Rng.randi_range(0, 1) == 0 else "herring"
		add(kind, c)


func add(kind: String, c: Vector2i) -> Dictionary:
	var st: Array = cfg().get("kinds", {}).get(kind, {}).get("stock", [20, 40])
	var n := Rng.randi_range(int(st[0]), int(st[1]))
	var s := {"id": next_id, "kind": kind, "col": c, "stock": n, "max": n}
	next_id += 1
	schools.append(s)
	return s


## Banc le plus proche d'une colonne (à `r` blocs au plus) qui a encore du poisson, ou {}.
func near(c: Vector2i, r: float) -> Dictionary:
	var best := {}
	var bd := r
	for s: Dictionary in schools:
		var d := Vector2(s["col"] - c).length()
		if d <= bd and int(s["stock"]) > 0:
			bd = d
			best = s
	return best


## Un poisson pris au banc proche (son espèce), "" s'il n'y en a pas.
func catch_near(c: Vector2i, r: float) -> String:
	var s := near(c, r)
	if s.is_empty():
		return ""
	s["stock"] = int(s["stock"]) - 1
	return str(s["kind"])


## Chaque matin : les bancs se repeuplent et dérivent d'une case.
func daily() -> void:
	var regen := int(cfg().get("regen_per_day", 3))
	for s: Dictionary in schools:
		s["stock"] = mini(int(s["max"]), int(s["stock"]) + regen)
		var c: Vector2i = s["col"] + Vector2i(Rng.randi_range(-1, 1), Rng.randi_range(-1, 1))
		if ships.nav.water_y(c) >= 0:
			s["col"] = c


func to_dict() -> Dictionary:
	var out := []
	for s: Dictionary in schools:
		out.append(
			{"id": s["id"], "kind": s["kind"], "col": [s["col"].x, s["col"].y], "stock": s["stock"], "max": s["max"]}
		)
	return {"schools": out, "next_id": next_id}


func from_dict(d: Dictionary) -> void:
	schools.clear()
	for e: Dictionary in d.get("schools", []):
		var c: Array = e["col"]
		schools.append(
			{
				"id": int(e["id"]),
				"kind": str(e["kind"]),
				"col": Vector2i(int(c[0]), int(c[1])),
				"stock": int(e["stock"]),
				"max": int(e["max"])
			}
		)
	next_id = int(d.get("next_id", schools.size() + 1))
