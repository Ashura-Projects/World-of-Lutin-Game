extends GutTest
## 1.5 : bateaux — plan (5 à 30 blocs, éléments, coût), chantier naval, mise à l'eau (débug instantané),
## équipage et embarquement, navigation, combat contre un pirate, canon côtier, ports, sauvegarde, ponton.

var sim: GameSim
var w: VoxelWorld


func before_each() -> void:
	GameClock.configure()
	GameClock.reset(true)
	Rng.set_seed(1515)
	GameSetup.reset_defaults()
	w = VoxelWorld.new(Vector3i(128, 16, 96))
	var stone := w.types.num("stone")
	var grass := w.types.num("grass")
	var water := w.types.num("water")
	for x in 128:
		for z in 96:
			w.set_raw(Vector3i(x, 0, z), stone)
			if x < 40:  # terre à l'ouest
				for y in range(1, 4):
					w.set_raw(Vector3i(x, y, z), stone)
				w.set_raw(Vector3i(x, 4, z), grass)
			else:  # mer à l'est (3 de fond)
				for y in range(1, 4):
					w.set_raw(Vector3i(x, y, z), water)
	sim = GameSim.new(w)
	sim.colony.spawn_start(Vector3i(30, 5, 48), 12)


func _run_s(seconds: float) -> void:
	for i in int(seconds * GameClock.ticks_per_second()):
		GameClock.step()
		sim.tick()


func _yard() -> int:
	return sim.structures.add("shipyard", Vector3i(36, 5, 46), true)


func test_plan_bornes_et_elements() -> void:
	for p: Dictionary in ShipDesign.presets():
		var d := ShipDesign.from_preset(p["id"])
		assert_true(ShipDesign.problems(d).is_empty(), "%s valide : %s" % [p["id"], ShipDesign.problems(d)])
		assert_false(ShipDesign.cost(d).is_empty())
	var d := ShipDesign.from_preset("frigate")
	d["length"] = 99
	ShipDesign.clamp_all(d)
	assert_eq(int(d["length"]), 30, "30 blocs au plus")
	d["length"] = 1
	ShipDesign.clamp_all(d)
	assert_eq(int(d["length"]), 5, "5 blocs au moins")
	d["height"] = 9
	ShipDesign.clamp_all(d)
	assert_eq(int(d["height"]), 4, "armature de 4 blocs de haut au plus")
	assert_eq(ShipDesign.class_name_of(ShipDesign.from_preset("man_o_war")), "Vaisseau de ligne (Man'O'War)")
	assert_eq(ShipDesign.class_name_of(ShipDesign.from_preset("galleon")), "Galion")
	assert_eq(ShipDesign.class_name_of(ShipDesign.from_preset("frigate")), "Frégate")
	var war := ShipDesign.from_preset("frigate")
	var trade := ShipDesign.from_preset("merchant")
	assert_gt(ShipDesign.cargo_capacity(trade), ShipDesign.cargo_capacity(war), "commerce : plus de coffres")
	assert_gt(int(war["cannons"]), int(trade["cannons"]), "guerre : plus de canons")
	var small := ShipDesign.from_preset("frigate")
	small["hammocks"] = 1
	assert_false(ShipDesign.problems(small).is_empty(), "hamacs obligatoires selon l'équipage")
	var names := ShipDesign.parts(war).map(func(x: Array) -> String: return str(x[1]))
	for want: String in ["Gouvernail", "Lit du capitaine", "Table des cartes", "Trappes en grille de fer"]:
		assert_true(names.has(want), want)


func test_chantier_construction_par_les_charpentiers() -> void:
	var yard := _yard()
	var d := ShipDesign.from_preset("cog")
	var c := ShipDesign.cost(d)
	for k: String in c:
		sim.colony.stock.take(k, 99999)
	var msg: Variant = sim.ships.start_build(yard, d)
	assert_true(msg is int, str(msg))
	var sh: Dictionary = sim.ships.ships[msg]
	assert_eq(sh["state"], "building")
	_run_s(2)
	assert_false(sh["paid"], "matériaux manquants : on attend")
	for k: String in c:
		sim.colony.stock.add(k, int(c[k]))
	sim.colony.stock.add("hammer", 4)
	for i in 3:
		assert_true(sim.production.assign_staff(yard, sim.colony.lutins[i]), "charpentier %d" % i)
	_run_s(2)
	assert_true(sh["paid"], "matériaux pris à la réserve")
	_run_s(120)
	assert_gt(float(sh["progress"]), 10.0, "les charpentiers de marine travaillent")
	sim.ships.finish_now(int(sh["id"]))
	assert_eq(sh["state"], "afloat")


func test_debug_instantane_et_equipage() -> void:
	var yard := _yard()
	var id: int = sim.ships.start_build(yard, ShipDesign.from_preset("frigate"), true)
	var sh: Dictionary = sim.ships.ships[id]
	assert_eq(sh["state"], "afloat", "débug : le navire apparaît fini à quai")
	assert_gt(sim.ships.nav.water_y(sim.ships.col_of(sh)), 0, "sur l'eau")
	assert_ne(sim.ships.order(id, "move", Vector2i(100, 48)), "", "sans capitaine ni timonier, il ne part pas")
	var n := ShipCrew.auto_fill(sim.ships, sh)
	assert_eq(n, 12, "12 lutins : tous embarqués")
	assert_eq(ShipCrew.count(sh, "captain"), 1)
	assert_eq(ShipCrew.count(sh, "helmsman"), 1)
	_run_s(60)
	assert_gt(ShipCrew.aboard(sim.ships, sh).size(), 6, "l'équipage est monté à bord")
	assert_eq(sim.ships.order(id, "move", Vector2i(100, 48)), "")
	_run_s(80)
	var p: Vector3 = sh["pos"]
	assert_lt(Vector2(p.x - 100, p.z - 48).length(), 3.0, "arrivé au large")
	var l := ShipCrew.aboard(sim.ships, sh)[0]
	assert_lt(Vector2(l.pos.x - p.x, l.pos.z - p.z).length(), 16.0, "le marin suit le navire")


func test_combat_contre_un_pirate_et_sauvegarde() -> void:
	var yard := _yard()
	var id: int = sim.ships.start_build(yard, ShipDesign.from_preset("frigate"), true)
	var sh: Dictionary = sim.ships.ships[id]
	ShipCrew.auto_fill(sim.ships, sh)
	_run_s(60)
	var pid := sim.ships.add_ship(ShipDesign.from_preset("sloop"), Vector2i(70, 48), "pirate")
	sim.ships.ships[pid]["npc_crew"] = 6
	var gold := sim.colony.stock.count("gold")
	assert_eq(sim.ships.order(id, "attack", Vector2i(70, 48), pid), "")
	_run_s(240)
	assert_false(sim.ships.ships.has(pid), "le pirate a coulé")
	assert_gt(sim.colony.stock.count("gold"), gold, "butin d'or")
	var gunner: Lutin = null
	for l in ShipCrew.aboard(sim.ships, sh):
		if sh["crew"][l.id] == "gunner":
			gunner = l
	assert_not_null(gunner)
	assert_gt(float(gunner.skills.get("gunnery", {}).get("xp", 0.0)) + Soldiering.skill_level(gunner, "gunnery"), 0.0)
	# sauvegarde : navires, équipage à bord
	sh["cargo"] = {"bread": 5}
	var d: Dictionary = JSON.parse_string(JSON.stringify(sim.ships.to_dict()))
	var ld: Dictionary = JSON.parse_string(JSON.stringify(gunner.to_dict()))
	var s2 := Ships.new(sim)
	s2.from_dict(d)
	assert_eq(s2.ships[id]["design"]["length"], sh["design"]["length"])
	assert_eq(int(s2.ships[id]["cargo"]["bread"]), 5)
	assert_eq(s2.ships[id]["crew"].size(), sh["crew"].size())
	var l2 := Lutin.new()
	l2.from_dict(ld)
	assert_eq(l2.ship_id, id, "le marin reste à bord après chargement")


func test_canon_cotier_touche_un_navire() -> void:
	var pid := sim.ships.add_ship(ShipDesign.from_preset("sloop"), Vector2i(60, 48), "pirate")
	var hp := float(sim.ships.ships[pid]["hp"])
	var target := Vector3i(60, 3, 48)
	sim.catapults.impact(target, "cannon")
	assert_lt(float(sim.ships.ships[pid]["hp"]), hp, "le boulet de la côte abîme le navire")


func test_ports_vendre_et_marchand() -> void:
	var id := sim.ships.add_ship(ShipDesign.from_preset("merchant"), Vector2i(60, 30), "player")
	var sh: Dictionary = sim.ships.ships[id]
	sim.ports.npc.append({"name": "Port-Salé", "cell": Vector3i(39, 5, 30), "water": Vector2i(60, 30)})
	sh["cargo"] = {"log": 20, "bread": 10}
	var gold := sim.colony.stock.count("gold")
	var msg := sim.ports.sell_cargo(sh)
	assert_true(msg.begins_with("Cargaison vendue"), msg)
	assert_gt(sim.colony.stock.count("gold"), gold)
	assert_eq(sim.ships.cargo_count(sh), 0)
	sim.colony.stock.add("gold", 200)
	assert_true(sim.ports.buy(sh, "iron_ingot", 5).contains("achetés"))
	# port du joueur : un navire marchand vient
	sim.structures.add("harbor_office", Vector3i(37, 5, 60), true)
	assert_false(sim.ports.player_port().is_empty())
	sim.ports.merchant_next_day = 0
	sim.ports.daily(1)
	var merchants := sim.ships.ships.values().filter(func(s: Dictionary) -> bool: return s["owner"] == "merchant")
	assert_eq(merchants.size(), 1, "un navire marchand arrive")


func test_ponton_a_la_surface() -> void:
	var under := Vector3i(60, 1, 20)
	assert_eq(BuildTool.surface_of_water(w, under), Vector3i(60, 3, 20), "le ponton monte à la surface")
	assert_true(DataRegistry.find("blocks", "blocks", "pontoon").get("floats", false))
	assert_eq(int(DataRegistry.find("blocks", "blocks", "pontoon")["default_shape"]), ShapeMesh.Shape.SLAB_TOP)
