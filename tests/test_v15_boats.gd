extends GutTest
## 1.5 : barques à rames (4 places, emportées selon la taille du navire, descendre et remonter à bord, pêcher),
## bancs de saumons, morues et harengs, et leurs plats.

var sim: GameSim
var w: VoxelWorld


func before_each() -> void:
	GameClock.configure()
	GameClock.reset(true)
	Rng.set_seed(77)
	GameSetup.reset_defaults()
	w = VoxelWorld.new(Vector3i(128, 16, 96))
	for x in 128:
		for z in 96:
			w.set_raw(Vector3i(x, 0, z), w.types.num("stone"))
			if x < 40:
				for y in range(1, 4):
					w.set_raw(Vector3i(x, y, z), w.types.num("stone"))
				w.set_raw(Vector3i(x, 4, z), w.types.num("grass"))
			else:
				for y in range(1, 4):
					w.set_raw(Vector3i(x, y, z), w.types.num("water"))
	sim = GameSim.new(w)
	sim.colony.spawn_start(Vector3i(30, 5, 48), 10)


func _run_s(seconds: float) -> void:
	for i in int(seconds * GameClock.ticks_per_second()):
		GameClock.step()
		sim.tick()


func test_barques_selon_la_taille() -> void:
	var n := []
	for p: String in ["sloop", "frigate", "galleon", "man_o_war"]:
		n.append(Rowboats.carried(ShipDesign.from_preset(p)))
	assert_eq(n, [1, 2, 3, 4], "plus le navire est gros, plus il a de barques")
	var id := sim.ships.add_ship(ShipDesign.from_preset("galleon"), Vector2i(70, 48), "player")
	assert_eq(Rowboats.aboard(sim.ships.ships[id]), 3)
	assert_eq(ShipCrew.capacity(sim.ships.ships[Rowboats.launch(sim.ships, sim.ships.ships[id])]), 4, "4 places")


func test_descendre_et_remonter_en_barque() -> void:
	var id := sim.ships.add_ship(ShipDesign.from_preset("frigate"), Vector2i(60, 48), "player")
	var sh: Dictionary = sim.ships.ships[id]
	ShipCrew.auto_fill(sim.ships, sh)
	for l: Lutin in sim.colony.lutins:
		if sh["crew"].has(l.id):
			l.ship_id = id
	var before := ShipCrew.aboard(sim.ships, sh).size()
	var bid: int = Rowboats.launch(sim.ships, sh, 4)
	var b: Dictionary = sim.ships.ships[bid]
	assert_eq(ShipCrew.aboard(sim.ships, b).size(), 4, "4 marins dans la barque")
	assert_eq(ShipCrew.aboard(sim.ships, sh).size(), before - 4)
	assert_eq(Rowboats.aboard(sh), 1, "une barque de moins à bord")
	# la barque va à terre puis tout le monde descend
	assert_eq(sim.ships.order(bid, "dock", Vector2i(41, 48)), "")
	_run_s(40)
	assert_true(b.get("docked", false), "la barque a accosté")
	ShipCrew.disembark_all(sim.ships, b)
	assert_eq(ShipCrew.aboard(sim.ships, b).size(), 0)
	# ils remontent : la barque prend l'équipage resté à terre et rejoint le navire
	assert_eq(Rowboats.take_shore_crew(sim.ships, b), 4, "4 places")
	_run_s(30)
	assert_eq(ShipCrew.aboard(sim.ships, b).size(), 4, "embarqués dans la barque à quai")
	assert_eq(sim.ships.order(bid, "join", Vector2i(-1, -1), id), "")
	_run_s(60)
	assert_false(sim.ships.ships.has(bid), "barque hissée")
	assert_eq(Rowboats.aboard(sh), 2, "barque revenue à bord")
	assert_eq(ShipCrew.aboard(sim.ships, sh).size(), before, "tout l'équipage est à bord")


func test_peche_en_barque_et_sur_la_rive() -> void:
	var yard := sim.structures.add("shipyard", Vector3i(36, 5, 30), true)
	var c: Dictionary = Rowboats.cfg()["cost"]
	for k: String in c:
		sim.colony.stock.add(k, int(c[k]))
	var bid: Variant = Rowboats.build_at(sim.ships, yard)
	assert_true(bid is int, str(bid))
	var b: Dictionary = sim.ships.ships[bid]
	var fisher := sim.colony.lutins[0]
	fisher.set_job("fisher")
	assert_eq(ShipCrew.assign(sim.ships, b, fisher, "rower"), "")
	_run_s(30)
	assert_eq(fisher.ship_id, int(bid), "le pêcheur est monté dans la barque")
	sim.ships.fish.add("cod", Vector2i(60, 30))
	assert_eq(sim.ships.order(bid, "fish", Vector2i(60, 30)), "")
	_run_s(90)
	assert_gt(int(b["cargo"].get("cod", 0)), 0, "morues pêchées en barque")
	# sur la rive : le banc tout proche donne son espèce
	sim.ships.fish.add("salmon", Vector2i(42, 60))
	assert_eq(sim.ships.fish.catch_near(Vector2i(39, 60), 6.0), "salmon")


func test_bancs_et_plats() -> void:
	for k: String in ["salmon", "cod", "herring"]:
		assert_eq(str(Stockpile._resource(k).get("category", "")), "food", k)
		var dishes := 0
		for r: Dictionary in DataRegistry.get_table("recipes")["recipes"]:
			if r["in"].has(k):
				dishes += 1
		assert_gt(dishes, 0, "un plat avec %s" % k)
	sim.ships.fish.setup_new()
	var kinds := {}
	for s: Dictionary in sim.ships.fish.schools:
		kinds[s["kind"]] = true
	assert_gt(sim.ships.fish.schools.size(), 1, "des bancs sur la mer")
	var d: Dictionary = JSON.parse_string(JSON.stringify(sim.ships.to_dict()))
	var s2 := Ships.new(sim)
	s2.from_dict(d)
	assert_eq(s2.fish.schools.size(), sim.ships.fish.schools.size(), "bancs sauvegardés")


## Corrections après relecture : débarquer, chantier démoli, route impossible, quitter une unité au camp.
func test_corrections_relecture() -> void:
	var id := sim.ships.add_ship(ShipDesign.from_preset("sloop"), Vector2i(43, 48), "player")
	var sh: Dictionary = sim.ships.ships[id]
	ShipCrew.auto_fill(sim.ships, sh)
	_run_s(30)
	assert_gt(ShipCrew.aboard(sim.ships, sh).size(), 0)
	ShipCrew.disembark_all(sim.ships, sh)
	_run_s(5)
	assert_eq(ShipCrew.aboard(sim.ships, sh).size(), 0, "« Tous débarquent » : ils restent à terre")
	# chantier démoli : matériaux rendus
	var yard := sim.structures.add("shipyard", Vector3i(36, 5, 30), true)
	var d := ShipDesign.from_preset("cog")
	var c := ShipDesign.cost(d)
	for k: String in c:
		sim.colony.stock.add(k, int(c[k]))
	var before := sim.colony.stock.count("plank")
	var bid: int = sim.ships.start_build(yard, d)
	assert_lt(sim.colony.stock.count("plank"), before)
	sim.structures.remove(yard)
	_run_s(2)
	assert_false(sim.ships.ships.has(bid), "navire en chantier abandonné")
	assert_eq(sim.colony.stock.count("plank"), before, "planches rendues")
	# marchand sans route vers le port : il repart
	var mid := sim.ships.add_ship(ShipDesign.from_preset("merchant"), Vector2i(100, 48), "merchant")
	sim.ships._route(sim.ships.ships[mid], Vector2i(10, 10), true)  # sur la terre : impossible
	_run_s(10)
	assert_false(sim.ships.ships.has(mid), "le marchand bloqué repart")
	# un soldat qui quitte l'unité au camp reprend sa vie
	var ids := []
	for l: Lutin in sim.colony.lutins:
		if l.ship_id < 0:
			ids.append(l.id)
	var uid := sim.units.create("Garde", ids[0], ids.slice(1, 3))
	sim.units.command(uid, "camp", Vector3i(20, 5, 20))
	var l2 := sim.colony.find_lutin(ids[1])
	sim.units._leave(l2)
	assert_true(l2.order.is_empty(), "ordre du camp oublié")
