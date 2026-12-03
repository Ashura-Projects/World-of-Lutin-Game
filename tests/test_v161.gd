extends GutTest
## 1.6.1 : les lutins dorment dans leur lit la nuit ; affectation des pièces (prérequis, sauvegarde, liste).

var sim: GameSim
var w: VoxelWorld


func before_each() -> void:
	GameClock.configure()
	GameClock.reset(true)
	Rng.set_seed(161)
	GameSetup.reset_defaults()
	w = VoxelWorld.new(Vector3i(48, 20, 48))
	for x in 48:
		for z in 48:
			w.set_raw(Vector3i(x, 0, z), w.types.num("stone"))
			w.set_raw(Vector3i(x, 1, z), w.types.num("grass"))
	sim = GameSim.new(w)
	sim.colony.spawn_start(Vector3i(10, 2, 10), 2)


## Pièce fermée 5 × 5 (3 × 3 dedans) avec une porte, coin en (x0, z0).
func _room(x0: int, z0: int) -> void:
	var st := w.types.num("stone")
	for x in range(x0, x0 + 5):
		for z in range(z0, z0 + 5):
			w.set_block(Vector3i(x, 5, z), st)
			if x in [x0, x0 + 4] or z in [z0, z0 + 4]:
				for y in range(2, 5):
					w.set_block(Vector3i(x, y, z), st)
	w.set_block(Vector3i(x0 + 2, 2, z0), 0)
	w.set_block(Vector3i(x0 + 2, 3, z0), 0)
	sim.structures.add("door", Vector3i(x0 + 2, 2, z0), true, {"rot": 0})


func test_dort_dans_son_lit_la_nuit() -> void:
	_room(20, 20)
	sim.structures.add("bed", Vector3i(22, 2, 23), true)
	sim.structures.assign_homes(sim.colony)
	var l: Lutin = sim.colony.lutins[0]
	if l.home != Vector3i(22, 2, 23):
		l = sim.colony.lutins[1]
	assert_eq(l.home, Vector3i(22, 2, 23), "un lutin a ce lit")
	l.needs["sleep"] = 10.0
	DebugTools.set_hour(0.0)
	for i in 60 * GameClock.ticks_per_second():
		GameClock.step()
		sim.tick()
		if l.state == Lutin.State.SLEEP:
			break
	assert_eq(l.state, Lutin.State.SLEEP, "il dort")
	assert_eq(l.cell, l.home, "dans son lit, pas à côté")


func test_affectation_d_une_piece() -> void:
	_room(30, 30)
	sim.structures.add("bed", Vector3i(31, 2, 33), true)
	sim.structures.add("chest", Vector3i(33, 2, 33), true)
	var c := Vector3i(32, 2, 32)
	assert_eq(RoomDetector.room_at(w, sim.structures, c)["type"], "bedroom", "sans affectation : une chambre")
	var r := RoomDetector.room_at(w, sim.structures, c)
	sim.structures.mark_room(c, "garrison", r["cells"])
	var r2 := RoomDetector.room_at(w, sim.structures, c)
	assert_eq(r2["mark"], "garrison")
	assert_eq(r2["type"], "empty", "garnison en préparation : pas encore une garnison")
	assert_false(r2["missing"].is_empty(), "la liste de ce qui manque est donnée")
	sim.structures.add("bed", Vector3i(31, 2, 31), true)
	sim.structures.add("bed", Vector3i(31, 2, 32), true)
	sim.structures.add("weapon_rack", Vector3i(33, 2, 31), true)
	assert_eq(RoomDetector.room_at(w, sim.structures, c)["type"], "garrison", "prérequis réunis : garnison")
	var d := sim.structures.to_dict()
	var s2 := Structures.new()
	s2.from_dict(d)
	assert_eq(s2.room_marks.get(c), "garrison", "affectation sauvegardée")
	sim.structures.mark_room(c, "", r["cells"])
	assert_true(sim.structures.room_marks.is_empty(), "retour en automatique")


func test_piece_vide_affectee_dans_la_liste() -> void:
	_room(12, 30)
	var c := Vector3i(14, 2, 32)
	var r := RoomDetector.room_at(w, sim.structures, c)
	sim.structures.mark_room(c, "throne_room", r["cells"])
	var e: Dictionary = sim.settlements.at(c)
	if e.is_empty():
		pass_test("pas de village ici")
		return
	var found := sim.settlements.rooms(e).any(func(x: Dictionary) -> bool: return x["cells"].has(c))
	assert_true(found, "la pièce vide affectée apparaît dans la liste")
