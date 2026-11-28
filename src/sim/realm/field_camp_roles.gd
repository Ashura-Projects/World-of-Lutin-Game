class_name FieldCampRoles
extends RefCounted
## Rôles du camp de campagne (1.5) : chasseur, cuisinier, médecin et repas des soldats. Voir FieldCamp.


## Chasseur : va vers le gibier le plus proche du camp, l'abat et rapporte la viande au coffre.
static func hunter(units: Units, u: Dictionary, fc: Dictionary) -> void:
	var l := units.colony.find_lutin(int(u.get("hunter", -1)))
	var fauna := units.colony.fauna_ref
	if l == null or fauna == null:
		return
	var c := FieldCamp.cfg()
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
		if not FieldCamp.GAME_KINDS.has(str(a["kind"])) or a.get("owned", false):
			continue
		var d := Vector3(a["cell"]).distance_to(Vector3(center))
		if d < bd:
			bd = d
			best = a
	return best


## Cuisinier : près du feu, il transforme la viande crue en rôtis (plus vite avec la compétence Cuisine).
static func cook(units: Units, u: Dictionary, fc: Dictionary) -> void:
	var l := units.colony.find_lutin(int(u.get("cook", -1)))
	if l == null or int(fc["chest"].get("meat", 0)) <= 0 or GameClock.is_night():
		return  # la nuit, le cuisinier dort comme les autres
	if Vector3(l.cell).distance_to(Vector3(fc["center"])) > 3.0:
		if l.order.get("cell", Vector3i(-1, -1, -1)) != fc["center"] + Vector3i(0, 0, 1):
			var spot: Vector3i = fc["center"] + Vector3i(0, 0, 1)
			LutinOrders.give(units.colony, units.colony.task_board, l, "move", spot, {"hold_s": 1.0e6})
		return
	var c := FieldCamp.cfg()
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
static func doctor(units: Units, u: Dictionary, fc: Dictionary) -> void:
	var doc := units.colony.find_lutin(int(u.get("doctor", -1)))
	if doc == null:
		return
	var c := FieldCamp.cfg()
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
static func meals(units: Units, u: Dictionary, fc: Dictionary) -> void:
	var chest: Dictionary = fc["chest"]
	for m: int in u["members"]:
		var l := units.colony.find_lutin(m)
		if l == null or float(l.needs.get("hunger", 100.0)) > float(FieldCamp.cfg().get("eat_below", 60)):
			continue
		for food: String in chest.keys():
			if food == "meat" or int(chest[food]) <= 0:
				continue
			if str(Stockpile._resource(food).get("category", "")) != "food":
				continue
			chest[food] = int(chest[food]) - 1
			l.needs["hunger"] = minf(100.0, float(l.needs["hunger"]) + float(Stockpile._resource(food).get("food", 45)))
			break
