extends GutTest
## 1.4.3 : vitrail posable, pont-levis sur une douve, pièces (plus d'objets = même pièce), ordres lointains,
## exploration immédiate, débug « débloquer », résolutions, icônes de ressources.

var sim: GameSim
var w: VoxelWorld


func before_each() -> void:
	GameClock.configure()
	GameClock.reset(true)
	Rng.set_seed(43)
	GameSetup.reset_defaults()
	w = VoxelWorld.new(Vector3i(96, 24, 96))
	for x in 96:
		for z in 96:
			w.set_raw(Vector3i(x, 0, z), w.types.num("stone"))
			w.set_raw(Vector3i(x, 1, z), w.types.num("grass"))
	sim = GameSim.new(w)
	sim.colony.spawn_start(Vector3i(20, 2, 20), 4)


func test_vitrail_dans_un_mur() -> void:
	var plank := w.types.num("plank_block")
	w.set_block(Vector3i(30, 3, 30), plank)
	sim.colony.stock.add("glass", 5)
	sim.colony.stock.add("plank", 5)
	var code := ShapeMesh.Shape.WINDOW_STAINED * 4
	assert_eq(sim.board.place_blueprints([Vector3i(30, 3, 30)], plank, false, code), 1)
	assert_eq(w.shapes.get(Vector3i(30, 3, 30), 0), code, "le mur devient un vitrail")


func test_pieces_plus_d_objets_reste_la_piece() -> void:
	var tags := ["bed", "bed", "bed", "storage", "storage"]
	assert_eq(RoomDetector.room_type(tags), "bedroom", "3 lits + 2 coffres : toujours une chambre")
	tags.append("weapons")
	assert_eq(RoomDetector.room_type(tags), "garrison", "+ un râtelier : garnison")
	assert_eq(RoomDetector.room_type(["bed", "bed", "bed", "bed"]), "dormitory", "4 lits : dortoir")
	assert_eq(RoomDetector.room_type(["bed", "bed"]), "house", "2 lits sans rangement : maison")


func test_pont_levis_sur_la_douve() -> void:
	var water := w.types.num("water")
	for x in range(28, 34):  # douve d'1 de large en z = 41, eau au niveau du sol
		w.set_block(Vector3i(x, 1, 41), water)
	sim.structures.add("drawbridge", Vector3i(30, 2, 40), true, {"rot": 2, "gate_w": 1, "gate_l": 2})
	var g: Dictionary = sim.gates.gates.values()[0]
	assert_true(g["open"], "baissé au départ")
	assert_true(Pathfinder.walkable(w, Vector3i(30, 2, 41)), "on marche sur le tablier au-dessus de l'eau")
	var path := Pathfinder.find(w, Vector3i(30, 2, 38), Vector3i(30, 2, 44), 3000)
	assert_false(path.is_empty(), "on traverse la douve")
	sim.gates.toggle(g["id"])
	assert_false(Pathfinder.walkable(w, Vector3i(30, 2, 41)), "levé : passage coupé")


func test_herse_ouverte_laisse_passer() -> void:
	sim.structures.add("portcullis", Vector3i(50, 2, 50), true, {"rot": 0})
	var g: Dictionary = sim.gates.gates.values()[0]
	assert_true(Pathfinder.walkable(w, Vector3i(50, 2, 50)), "levée : on passe")
	sim.gates.toggle(g["id"])
	assert_false(Pathfinder.walkable(w, Vector3i(50, 2, 50)), "baissée : bloquée")


func test_ordre_lointain_par_etapes() -> void:
	var l: Lutin = sim.colony.lutins[0]
	var far := Vector3i(90, 2, 90)
	assert_true(LutinOrders.give(sim.colony, sim.board, l, "move", far))
	for i in 120 * GameClock.ticks_per_second():
		GameClock.step()
		sim.tick()
		if Colony._near(l.cell, far, 1):
			break
	assert_true(Colony._near(l.cell, far, 1), "arrivé au bout de la carte (%s)" % l.cell)


func test_explorer_de_nuit_part_tout_de_suite() -> void:
	DebugTools.set_hour(0.0)
	assert_true(GameClock.is_night())
	var l: Lutin = sim.colony.lutins[0]
	assert_true(LutinOrders.give(sim.colony, sim.board, l, "explore", l.cell))
	sim.colony.tick()
	assert_ne(l.state, Lutin.State.SLEEP, "il ne campe pas tout de suite")


func test_debug_debloquer() -> void:
	var l: Lutin = sim.colony.lutins[0]
	var st := w.types.num("stone")
	l.place_at(Vector3i(70, 2, 70))  # enfermé dans un puits de pierre
	for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
		for y in range(2, 5):
			w.set_block(Vector3i(70, y, 70) + d, st)
	assert_true(DebugTools.is_stuck(sim.colony, l))
	assert_false(DebugTools.is_stuck(sim.colony, sim.colony.lutins[1]))
	assert_eq(DebugTools.unstick_all(sim), 1)
	assert_true(Colony._near(l.cell, sim.colony.stock.pos, 12), "ramené près de la charrette")


func test_resolutions_limitees_a_l_ecran() -> void:
	var r := Graphics.resolutions(Vector2i(1280, 720))
	assert_eq(r[-1][1], 720, "le maximum est l'écran")
	for e: Array in r:
		assert_true(int(e[1]) <= 720, "%s ne dépasse pas l'écran" % e[2])
	var big := Graphics.resolutions(Vector2i(3840, 2160))
	assert_true(big.size() > r.size(), "écran 4K : plus de choix")


func test_icones_des_ressources() -> void:
	assert_eq(ResIcon._kind_of("food")[0], "ear", "nourriture : un épi")
	assert_eq(ResIcon._kind_of("log")[0], "log", "bûche")
	assert_eq(ResIcon._kind_of("gold")[0], "coins", "or : pièces")
	for r: Dictionary in DataRegistry.get_table("resources").get("resources", []):
		assert_ne(str(ResIcon._kind_of(str(r["id"]))[0]), "", "dessin pour %s" % r["id"])
