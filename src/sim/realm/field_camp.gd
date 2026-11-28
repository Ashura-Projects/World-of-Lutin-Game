class_name FieldCamp
extends RefCounted
## Ordre « Monter le camp » (1.5) : l'unité marche jusqu'à la zone choisie et y bâtit un camp de campagne —
## feu de camp au centre, tentes en cercle bien espacées, torches provisoires et un coffre. Ensuite quartier libre
## jusqu'au prochain ordre. Gardes : deux équipes (jour et nuit) de 1 à 10 gardes chacune, en poste espacés tout
## autour du bord du camp. Rôles : le chasseur ramène du gibier, le cuisinier le prépare, le médecin soigne les
## blessés ; chacun progresse en faisant son métier (compétences Chasse, Cuisine, Médecine).
## Valeurs : data/military.json › field_camp. État : unité["fcamp"] (sauvegardé avec l'unité).

const GAME_KINDS := ["deer", "boar", "buffalo", "turkey"]


static func cfg() -> Dictionary:
	return DataRegistry.get_table("military").get("field_camp", {})


## Bornes du nombre de gardes par équipe.
static func clamp_guards(n: int) -> int:
	return clampi(n, int(cfg().get("guards_min", 1)), int(cfg().get("guards_max", 10)))


## Donne l'ordre : plan du camp autour de `cell`, provisions prises à la réserve, marche vers la zone.
static func start(units: Units, u: Dictionary, cell: Vector3i) -> void:
	var w := units.colony.world
	leave(units, u)
	UnitCamp.break_camp(units, u)
	var center := Pathfinder.snap(w, cell)
	if center.y < 0:
		EventBus.alert.emit("alerte", "Impossible de camper ici.")
		return
	var fc := {
		"center": center,
		"phase": "march",
		"plan": plan(units, u, center),
		"ids": [],
		"chest": {},
		"progress": 0.0,
		"hunt": {},
		"cook_t": 0.0,
		"since": GameClock.tick_index
	}
	_provisions(units, u, fc)
	u["fcamp"] = fc
	u["order"] = "camp"
	u["cell"] = center
	var places := _around(w, center, int(cfg().get("tent_radius", 5)) - 2, u["members"].size())
	for i in u["members"].size():
		var l := units.colony.find_lutin(u["members"][i])
		if l != null:
			LutinOrders.give(units.colony, units.colony.task_board, l, "move", places[i], {"hold_s": 1.0e6})
	EventBus.alert.emit("info", "%s part monter le camp." % u["name"])


## Plan du camp : [kind, case, sens] — feu au centre, tentes en cercle, torches entre les tentes, coffre.
static func plan(units: Units, u: Dictionary, center: Vector3i) -> Array:
	var w := units.colony.world
	var c := cfg()
	var out: Array = [["campfire", center, 0]]
	var tents := maxi(1, ceili(u["members"].size() / 2.0))
	var r := float(c.get("tent_radius", 5)) + floorf(tents / 8.0)  # grand camp : cercle plus large
	var used := {Vector2i(center.x, center.z): true}
	for i in tents:
		var a := TAU * i / tents
		var p := _free(w, center + Vector3i(roundi(cos(a) * r), 0, roundi(sin(a) * r)), used)
		if p.y >= 0:
			out.append(["camp_tent", p, posmod(roundi(-a / (PI / 2.0)) + 2, 4)])
	var nt := int(c.get("torches", 6))
	var tr := r + 2.0
	for i in nt:
		var a := TAU * (i + 0.5) / nt
		var p := _free(w, center + Vector3i(roundi(cos(a) * tr), 0, roundi(sin(a) * tr)), used)
		if p.y >= 0:
			out.append(["camp_torch", p, 0])
	var chest := _free(w, center + Vector3i(2, 0, 1), used)
	if chest.y >= 0:
		out.append(["camp_chest", chest, 0])
	return out


static func _free(w: VoxelWorld, p: Vector3i, used: Dictionary) -> Vector3i:
	for rr in range(0, 4):
		for dx in range(-rr, rr + 1):
			for dz in range(-rr, rr + 1):
				if maxi(absi(dx), absi(dz)) != rr:
					continue
				var q := Pathfinder.snap(w, p + Vector3i(dx, 0, dz))
				if q.y >= 0 and not used.has(Vector2i(q.x, q.z)):
					used[Vector2i(q.x, q.z)] = true
					return q
	return Vector3i(-1, -1, -1)


## n cases marchables en cercle autour du centre (une par lutin).
static func _around(w: VoxelWorld, center: Vector3i, r: int, n: int) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var used := {Vector2i(center.x, center.z): true}
	for i in n:
		var a := TAU * i / maxi(1, n)
		var q := _free(w, center + Vector3i(roundi(cos(a) * r), 0, roundi(sin(a) * r)), used)
		out.append(q if q.y >= 0 else center)
	return out


## Provisions : quelques repas par soldat pris à la réserve et rangés dans le coffre du camp.
static func _provisions(units: Units, u: Dictionary, fc: Dictionary) -> void:
	var want: int = int(cfg().get("provisions_per_member", 2)) * u["members"].size()
	var stock := units.colony.stock
	for food: String in stock.items.keys():
		if want <= 0:
			break
		if str(Stockpile._resource(food).get("category", "")) != "food":
			continue
		var n := stock.take(food, want)
		if n > 0:
			fc["chest"][food] = int(fc["chest"].get(food, 0)) + n
			want -= n


## Lever le camp : objets retirés, ce qui reste dans le coffre revient à la réserve.
static func leave(units: Units, u: Dictionary) -> void:
	var fc: Dictionary = u.get("fcamp", {})
	if fc.is_empty():
		return
	var st: Structures = units.colony.structures
	for id: int in fc.get("ids", []):
		if st != null and st.items.has(id):
			st.remove(id)
	for k: String in fc.get("chest", {}):
		units.colony.stock.add(k, int(fc["chest"][k]))
	u.erase("fcamp")


## Chaque seconde : marche, construction, puis vie du camp (gardes, chasseur, cuisinier, médecin, repas).
static func tick_second(units: Units) -> void:
	for u: Dictionary in units.units.values():
		var fc: Dictionary = u.get("fcamp", {})
		if fc.is_empty() or u["order"] != "camp":
			continue
		match str(fc["phase"]):
			"march":
				_march(units, u, fc)
			"build":
				_build(units, u, fc)
			"settled":
				_guards(units, u, fc)
				_free_time(units, u, fc)
				_hunter(units, u, fc)
				_cook(units, u, fc)
				_doctor(units, u, fc)
				_meals(units, u, fc)


static func _march(units: Units, u: Dictionary, fc: Dictionary) -> void:
	var near := 0
	for m: int in u["members"]:
		var l := units.colony.find_lutin(m)
		if l != null and Vector3(l.cell).distance_to(Vector3(fc["center"])) <= float(cfg().get("tent_radius", 5)) + 2:
			near += 1
	var late: bool = (
		GameClock.tick_index - int(fc["since"]) > int(cfg().get("march_max_s", 240)) * GameClock.ticks_per_second()
	)
	if near * 2 >= u["members"].size() or late:
		fc["phase"] = "build"
		EventBus.alert.emit("info", "%s arrive et monte le camp." % u["name"])


## Construction : chaque soldat sur place avance le travail ; les pièces apparaissent une à une (feu d'abord).
static func _build(units: Units, u: Dictionary, fc: Dictionary) -> void:
	var plan_left: Array = fc["plan"]
	if plan_left.is_empty():
		fc["phase"] = "settled"
		EventBus.alert.emit("info", "Le camp de %s est monté : quartier libre." % u["name"])
		return
	var workers := 0
	for m: int in u["members"]:
		var l := units.colony.find_lutin(m)
		if l != null and Vector3(l.cell).distance_to(Vector3(fc["center"])) <= float(cfg().get("tent_radius", 5)) + 4:
			workers += 1
	fc["progress"] = float(fc["progress"]) + workers
	var per := float(cfg().get("build_work_per_piece", 6))
	var st: Structures = units.colony.structures
	while float(fc["progress"]) >= per and not plan_left.is_empty():
		fc["progress"] = float(fc["progress"]) - per
		var p: Array = plan_left.pop_front()
		if st != null and st.footprint_free(str(p[0]), p[1], int(p[2])):
			fc["ids"].append(st.add(str(p[0]), p[1], true, {"camp": u["id"], "rot": int(p[2])}))
		# un bâtisseur va à la pièce suivante (on les voit travailler)
		if not plan_left.is_empty():
			var l := units.colony.find_lutin(u["members"][fc["ids"].size() % u["members"].size()])
			if l != null:
				LutinOrders.give(units.colony, units.colony.task_board, l, "move", plan_left[0][1], {"hold_s": 1.0e6})


## Postes de garde : n cases espacées sur le cercle du bord du camp (au-delà des torches).
static func posts(units: Units, u: Dictionary, fc: Dictionary, n: int) -> Array[Vector3i]:
	var r := float(cfg().get("guard_radius", 9))
	var tents := maxi(1, ceili(u["members"].size() / 2.0))
	return _around(units.colony.world, fc["center"], roundi(r + floorf(tents / 8.0)), n)


## Les deux équipes de gardes : choisies parmi les soldats (pas le commandant ni les rôles).
static func guard_teams(u: Dictionary) -> Array:
	var n := clamp_guards(int(u.get("guards", 2)))
	var roles := [int(u["captain"]), int(u.get("cook", -1)), int(u.get("hunter", -1)), int(u.get("doctor", -1))]
	var pool := Array(u["members"]).filter(func(m: int) -> bool: return not roles.has(m))
	var day := pool.slice(0, mini(n, pool.size()))
	var night := pool.slice(day.size(), mini(day.size() + n, pool.size()))
	return [day, night]


static func _guards(units: Units, u: Dictionary, fc: Dictionary) -> void:
	var teams := guard_teams(u)
	var night := GameClock.is_night()
	var on: Array = teams[1] if night else teams[0]
	var spots := posts(units, u, fc, on.size())
	for i in on.size():
		var l := units.colony.find_lutin(on[i])
		if l == null:
			continue
		if l.order.get("cell", Vector3i(-1, -1, -1)) != spots[i] or l.order.get("kind", "") != "move":
			LutinOrders.give(units.colony, units.colony.task_board, l, "move", spots[i], {"hold_s": 1.0e6})
	fc["on_duty"] = on


## Quartier libre : les soldats sans poste flânent près du feu le jour et dorment sous leur tente la nuit.
static func _free_time(units: Units, u: Dictionary, fc: Dictionary) -> void:
	var busy: Array = fc.get("on_duty", []).duplicate()
	busy.append_array([int(u.get("hunter", -1)), int(u.get("doctor", -1))])
	var tents: Array = fc["ids"].filter(
		func(id: int) -> bool: return str(units.colony.structures.items.get(id, {}).get("kind", "")) == "camp_tent"
	)
	var night := GameClock.is_night()
	var r := int(cfg().get("free_wander_radius", 4))
	for i in u["members"].size():
		var m: int = u["members"][i]
		var l := units.colony.find_lutin(m)
		if l == null or busy.has(m) or l.mobilized:
			continue
		var holding: bool = l.order.get("kind", "") == "move" and int(l.order.get("stage", 0)) == 1
		if night:
			if tents.is_empty():
				continue
			var t: Dictionary = units.colony.structures.items.get(tents[(i / 2) % tents.size()], {})
			if t.is_empty():
				continue
			var bed: Vector3i = t["cell"] + Vector3i(i % 2, 0, 1)
			if not l.order.get("camp_sleep", false) or l.order.get("cell", Vector3i.ZERO) != bed:
				LutinOrders.give(
					units.colony, units.colony.task_board, l, "move", bed, {"hold_s": 1.0e6, "camp_sleep": true}
				)
		elif not holding or l.order.get("camp_sleep", false) or Rng.randi_range(0, 19) == 0:
			var c: Vector3i = fc["center"]
			var spot := Pathfinder.snap(
				units.colony.world, c + Vector3i(Rng.randi_range(-r, r), 0, Rng.randi_range(-r, r))
			)
			if spot.y >= 0 and spot != c:
				LutinOrders.give(units.colony, units.colony.task_board, l, "move", spot, {"hold_s": 1.0e6})


## Chasseur : va vers le gibier le plus proche du camp, l'abat et rapporte la viande au coffre.
static func _hunter(units: Units, u: Dictionary, fc: Dictionary) -> void:
	var l := units.colony.find_lutin(int(u.get("hunter", -1)))
	var fauna := units.colony.fauna_ref
	if l == null or fauna == null:
		return
	var c := cfg()
	var h: Dictionary = fc["hunt"]
	if int(fc["chest"].get("meat", 0)) >= int(c.get("meat_stock_per_member", 2)) * u["members"].size():
		h.clear()
		return
	var prey := fauna.find(int(h.get("prey", -1)))
	if prey.is_empty():
		prey = _nearest_game(fauna, fc["center"], float(c.get("hunt_radius", 30)))
		if prey.is_empty():
			return
		h["prey"] = prey["id"]
		h["t"] = 0.0
	var dist := Vector3(l.cell).distance_to(Vector3(prey["cell"]))
	if dist > 2.5:
		if l.order.get("cell", Vector3i(-1, -1, -1)).distance_to(prey["cell"]) > 2.0 or l.order.is_empty():
			LutinOrders.give(units.colony, units.colony.task_board, l, "move", prey["cell"], {"hold_s": 5.0})
		return
	var lvl := Soldiering.skill_level(l, "hunting")
	h["t"] = float(h.get("t", 0.0)) + 1.0 + lvl * float(c.get("hunt_speed_per_level", 0.1))
	if float(h["t"]) < float(c.get("hunt_time_s", 4)):
		return
	var d := fauna.def(prey["kind"])
	var meat := int(
		round(float(d.get("drop", {}).get("meat", 3)) * (1.0 + lvl * float(c.get("hunt_meat_per_level", 0.08))))
	)
	fauna.damage(int(prey["id"]), 1.0e6)
	fc["chest"]["meat"] = int(fc["chest"].get("meat", 0)) + meat
	if d.get("drop", {}).has("hide"):
		fc["chest"]["hide"] = int(fc["chest"].get("hide", 0)) + int(d["drop"]["hide"])
	Soldiering.add_skill_xp(l, "hunting", float(c.get("hunt_xp_per_kill", 12)))
	h.clear()
	LutinOrders.give(
		units.colony, units.colony.task_board, l, "move", fc["center"] + Vector3i(1, 0, 0), {"hold_s": 8.0}
	)


static func _nearest_game(fauna: Fauna, center: Vector3i, radius: float) -> Dictionary:
	var best := {}
	var bd := radius
	for a: Dictionary in fauna.animals:
		if not GAME_KINDS.has(str(a["kind"])) or a.get("owned", false):
			continue
		var d := Vector3(a["cell"]).distance_to(Vector3(center))
		if d < bd:
			bd = d
			best = a
	return best


## Cuisinier : près du feu, il transforme la viande crue en rôtis (plus vite avec la compétence Cuisine).
static func _cook(units: Units, u: Dictionary, fc: Dictionary) -> void:
	var l := units.colony.find_lutin(int(u.get("cook", -1)))
	if l == null or int(fc["chest"].get("meat", 0)) <= 0:
		return
	if Vector3(l.cell).distance_to(Vector3(fc["center"])) > 3.0:
		if l.order.get("cell", Vector3i(-1, -1, -1)) != fc["center"] + Vector3i(0, 0, 1):
			var spot: Vector3i = fc["center"] + Vector3i(0, 0, 1)
			LutinOrders.give(units.colony, units.colony.task_board, l, "move", spot, {"hold_s": 1.0e6})
		return
	var c := cfg()
	var lvl := Soldiering.skill_level(l, "cooking")
	fc["cook_t"] = float(fc["cook_t"]) + 1.0 + lvl * float(c.get("cook_speed_per_level", 0.1))
	if float(fc["cook_t"]) < float(c.get("cook_time_s", 6)):
		return
	fc["cook_t"] = 0.0
	fc["chest"]["meat"] = int(fc["chest"]["meat"]) - 1
	var meals := 1 + int(lvl * float(c.get("cook_meals_per_level", 0.1)))
	fc["chest"]["roast"] = int(fc["chest"].get("roast", 0)) + meals
	Soldiering.add_skill_xp(l, "cooking", float(c.get("cook_xp_per_meal", 3)) * meals)


## Médecin : soigne le blessé le plus atteint du camp ; plus il soigne, plus il soigne vite (Médecine).
static func _doctor(units: Units, u: Dictionary, fc: Dictionary) -> void:
	var doc := units.colony.find_lutin(int(u.get("doctor", -1)))
	if doc == null:
		return
	var c := cfg()
	var worst: Lutin = null
	var gap := 0.5
	for m: int in u["members"]:
		var l := units.colony.find_lutin(m)
		if l == null:
			continue
		var miss := Soldiering.max_hp(l) - l.hp
		if miss > gap and Vector3(l.cell).distance_to(Vector3(fc["center"])) <= float(c.get("guard_radius", 9)) + 4:
			gap = miss
			worst = l
	if worst == null:
		return
	if Vector3(doc.cell).distance_to(Vector3(worst.cell)) > float(c.get("doctor_range", 2)):
		if doc.order.get("cell", Vector3i(-1, -1, -1)) != worst.cell:
			LutinOrders.give(units.colony, units.colony.task_board, doc, "move", worst.cell, {"hold_s": 6.0})
		return
	var lvl := Soldiering.skill_level(doc, "medicine")
	var heal := minf(
		gap, float(c.get("doctor_heal_per_s", 1.0)) * (1.0 + lvl * float(c.get("doctor_heal_per_level", 0.12)))
	)
	worst.hp += heal
	Soldiering.add_skill_xp(doc, "medicine", heal * float(c.get("doctor_xp_per_hp", 0.5)))


## Repas : un soldat qui a faim prend un plat du coffre du camp (rôti du cuisinier, sinon provisions).
static func _meals(units: Units, u: Dictionary, fc: Dictionary) -> void:
	var chest: Dictionary = fc["chest"]
	for m: int in u["members"]:
		var l := units.colony.find_lutin(m)
		if l == null or float(l.needs.get("hunger", 100.0)) > float(cfg().get("eat_below", 60)):
			continue
		for food: String in chest.keys():
			if food == "meat" or int(chest[food]) <= 0:
				continue
			if str(Stockpile._resource(food).get("category", "")) != "food":
				continue
			chest[food] = int(chest[food]) - 1
			l.needs["hunger"] = minf(100.0, float(l.needs["hunger"]) + float(Stockpile._resource(food).get("food", 45)))
			break


## Sauvegarde (cases en tableaux).
static func to_dict(fc: Dictionary) -> Dictionary:
	var c: Vector3i = fc["center"]
	var plan_out := []
	for p: Array in fc["plan"]:
		plan_out.append([p[0], [p[1].x, p[1].y, p[1].z], p[2]])
	return {
		"center": [c.x, c.y, c.z],
		"phase": fc["phase"],
		"plan": plan_out,
		"ids": fc["ids"],
		"chest": fc["chest"],
		"progress": fc["progress"],
		"cook_t": fc["cook_t"],
		"since": fc["since"]
	}


static func from_dict(d: Dictionary) -> Dictionary:
	if d.is_empty():
		return {}
	var c: Array = d["center"]
	var plan_in := []
	for p: Array in d.get("plan", []):
		plan_in.append([str(p[0]), Vector3i(int(p[1][0]), int(p[1][1]), int(p[1][2])), int(p[2])])
	var chest := {}
	for k: String in d.get("chest", {}):
		chest[k] = int(d["chest"][k])
	return {
		"center": Vector3i(int(c[0]), int(c[1]), int(c[2])),
		"phase": str(d.get("phase", "settled")),
		"plan": plan_in,
		"ids": Array(d.get("ids", [])).map(func(x: Variant) -> int: return int(x)),
		"chest": chest,
		"progress": float(d.get("progress", 0.0)),
		"hunt": {},
		"cook_t": float(d.get("cook_t", 0.0)),
		"since": int(d.get("since", 0))
	}


## Débug : le camp est monté tout de suite (soldats placés, toutes les pièces posées).
static func finish_now(units: Units, u: Dictionary) -> void:
	var fc: Dictionary = u.get("fcamp", {})
	if fc.is_empty():
		return
	fc["phase"] = "build"
	fc["progress"] = 1.0e9
	_build(units, u, fc)
	_build(units, u, fc)
	var places := _around(units.colony.world, fc["center"], int(cfg().get("tent_radius", 5)) - 2, u["members"].size())
	for i in u["members"].size():
		var l := units.colony.find_lutin(u["members"][i])
		if l != null:
			l.place_at(places[i])
	_guards(units, u, fc)
	for m: int in fc.get("on_duty", []):
		var l := units.colony.find_lutin(m)
		if l != null and not l.order.is_empty():
			l.place_at(l.order["cell"])
