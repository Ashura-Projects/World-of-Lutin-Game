extends GutTest
## 1.5 : ordre « Monter le camp » — feu au centre, tentes en cercle, torches, coffre ; deux équipes de gardes au
## bord du camp ; chasseur, cuisinier, médecin qui progressent ; sauvegarde ; lever le camp.

var sim: GameSim
var w: VoxelWorld


func before_each() -> void:
	GameClock.configure()
	GameClock.reset(true)
	Rng.set_seed(15)
	GameSetup.reset_defaults()
	w = VoxelWorld.new(Vector3i(80, 24, 80))
	for x in 80:
		for z in 80:
			w.set_raw(Vector3i(x, 0, z), w.types.num("stone"))
			w.set_raw(Vector3i(x, 1, z), w.types.num("grass"))
	sim = GameSim.new(w)
	sim.colony.spawn_start(Vector3i(20, 2, 20), 12)
	sim.colony.stock.add("bread", 40)


func _unit() -> Dictionary:
	var ids := []
	for l: Lutin in sim.colony.lutins:
		ids.append(l.id)
	var uid := sim.units.create("Avant-garde", ids[0], ids.slice(1, 12))
	return sim.units.units[uid]


func _run_s(seconds: int) -> void:
	for i in seconds * GameClock.ticks_per_second():
		GameClock.step()
		sim.tick()


func _kinds(u: Dictionary) -> Dictionary:
	var out := {}
	for id: int in u["fcamp"]["ids"]:
		var k: String = sim.structures.items[id]["kind"]
		out[k] = int(out.get(k, 0)) + 1
	return out


func test_camp_monte_dans_la_zone() -> void:
	var u := _unit()
	sim.units.command(u["id"], "camp", Vector3i(45, 2, 45))
	assert_eq(u["order"], "camp")
	assert_eq(u["fcamp"]["phase"], "march")
	var food := 0
	for k: String in u["fcamp"]["chest"]:
		food += int(u["fcamp"]["chest"][k])
	assert_eq(food, 24, "provisions dans le coffre : 2 repas par soldat")
	_run_s(150)
	assert_eq(u["fcamp"]["phase"], "settled", "camp monté")
	var k := _kinds(u)
	assert_eq(k.get("campfire", 0), 1, "un feu")
	assert_eq(k.get("camp_tent", 0), 6, "une tente pour deux")
	assert_gt(k.get("camp_torch", 0), 3, "torches provisoires")
	assert_eq(k.get("camp_chest", 0), 1, "un coffre")
	var fire: Vector3i = u["fcamp"]["center"]
	assert_lt(Vector2(fire.x - 45, fire.z - 45).length(), 2.0, "le feu au centre de la zone")
	var rs := []
	for id: int in u["fcamp"]["ids"]:
		var s: Dictionary = sim.structures.items[id]
		if s["kind"] == "camp_tent":
			rs.append(Vector2(s["cell"].x - fire.x, s["cell"].z - fire.z).length())
	assert_lt(rs.max() - rs.min(), 2.5, "tentes en cercle autour du feu")


func test_deux_equipes_de_gardes() -> void:
	var u := _unit()
	u["guards"] = 3
	var teams := FieldCamp.guard_teams(u)
	assert_eq(teams[0].size(), 3, "3 gardes de jour")
	assert_eq(teams[1].size(), 3, "3 gardes de nuit")
	for m: int in teams[0]:
		assert_false(teams[1].has(m), "équipes différentes")
	assert_false(teams[0].has(int(u["captain"])), "le commandant n'est pas de garde")
	u["guards"] = 50
	assert_eq(FieldCamp.clamp_guards(int(u["guards"])), 10, "10 par équipe au plus")
	assert_eq(FieldCamp.clamp_guards(0), 1, "1 par équipe au moins")
	u["guards"] = 3
	sim.units.command(u["id"], "camp", Vector3i(45, 2, 45))
	_run_s(200)
	var fire: Vector3i = u["fcamp"]["center"]
	var on: Array = u["fcamp"].get("on_duty", [])
	assert_eq(on.size(), 3)
	var angles := []
	for m: int in on:
		var l := sim.colony.find_lutin(m)
		var d := Vector2(l.cell.x - fire.x, l.cell.z - fire.z)
		assert_gt(d.length(), 6.5, "garde au bord du camp")
		angles.append(d.angle())
	angles.sort()
	assert_gt(angles[1] - angles[0], 1.0, "gardes espacés autour du camp")


func test_roles_chasseur_cuisinier_medecin() -> void:
	var u := _unit()
	var hunter: int = u["members"][1]
	var cook: int = u["members"][2]
	var doc: int = u["members"][3]
	UnitSetup.set_role(u, "hunter", hunter)
	UnitSetup.set_role(u, "cook", cook)
	UnitSetup.set_role(u, "doctor", doc)
	assert_eq(int(u["hunter"]), hunter)
	UnitSetup.set_role(u, "doctor", hunter)  # un seul rôle par lutin
	assert_eq(int(u["hunter"]), -1)
	UnitSetup.set_role(u, "hunter", hunter)
	UnitSetup.set_role(u, "doctor", doc)
	sim.units.command(u["id"], "camp", Vector3i(45, 2, 45))
	_run_s(150)
	var fc: Dictionary = u["fcamp"]
	sim.fauna.spawn("deer", Pathfinder.snap(w, fc["center"] + Vector3i(6, 0, 6)))
	var hurt := sim.colony.find_lutin(u["members"][5])
	hurt.hp = 10.0
	var before := hurt.hp
	_run_s(90)
	var hl := sim.colony.find_lutin(hunter)
	assert_gt(
		int(hl.skills.get("hunting", {}).get("xp", 0)) + Soldiering.skill_level(hl, "hunting"),
		0,
		"le chasseur progresse"
	)
	assert_true(int(fc["chest"].get("roast", 0)) > 0 or int(fc["chest"].get("meat", 0)) > 0, "gibier rapporté")
	assert_gt(hurt.hp, before + 5.0, "le médecin soigne")
	var dl := sim.colony.find_lutin(doc)
	assert_gt(float(dl.skills.get("medicine", {}).get("xp", 0.0)) + Soldiering.skill_level(dl, "medicine"), 0.0)


func test_cuisinier_et_medecin_progressent_avec_le_niveau() -> void:
	var l := sim.colony.lutins[1]
	for i in 30:
		Soldiering.add_skill_xp(l, "medicine", 60)
	assert_gt(Soldiering.skill_level(l, "medicine"), 3, "le médecin monte de niveau en soignant")


func test_sauvegarde_et_lever_le_camp() -> void:
	var u := _unit()
	UnitSetup.set_role(u, "hunter", u["members"][1])
	u["guards"] = 4
	sim.units.command(u["id"], "camp", Vector3i(45, 2, 45))
	_run_s(150)
	var d := sim.units.to_dict()
	var n_ids: int = u["fcamp"]["ids"].size()
	var u2 := Units.new(sim.colony, sim.combat)
	u2.from_dict(JSON.parse_string(JSON.stringify(d)))
	var back: Dictionary = u2.units[u["id"]]
	assert_eq(int(back["guards"]), 4)
	assert_eq(int(back["hunter"]), int(u["members"][1]))
	assert_eq(back["fcamp"]["ids"].size(), n_ids)
	assert_eq(back["fcamp"]["center"], u["fcamp"]["center"])
	sim.units.active = sim.units
	var bread_before := sim.colony.stock.count("bread")
	sim.units.command(u["id"], "return")
	assert_false(u.has("fcamp"), "camp levé")
	for id: int in back["fcamp"]["ids"]:
		assert_false(sim.structures.items.has(id), "objets du camp retirés")
	assert_gte(sim.colony.stock.count("bread"), bread_before, "les provisions reviennent")
