extends GutTest
## 1.6.0 : échelles, choix du métier en menu, sélection de plusieurs lutins, blocs et décors, pièces détaillées.

var sim: GameSim
var w: VoxelWorld


func before_each() -> void:
	GameClock.configure()
	GameClock.reset(true)
	Rng.set_seed(160)
	GameSetup.reset_defaults()
	w = VoxelWorld.new(Vector3i(48, 24, 48))
	for x in 48:
		for z in 48:
			w.set_raw(Vector3i(x, 0, z), w.types.num("stone"))
			for y in range(1, 6):
				w.set_raw(Vector3i(x, y, z), w.types.num("stone"))
			w.set_raw(Vector3i(x, 6, z), w.types.num("grass"))
	sim = GameSim.new(w)
	sim.colony.spawn_start(Vector3i(10, 7, 10), 4)


func test_echelle_le_long_d_un_mur() -> void:
	var st := w.types.num("stone")
	for y in range(7, 12):  # mur de 5 de haut
		w.set_block(Vector3i(30, y, 30), st)
	sim.structures.add("ladder", Vector3i(30, 7, 29), true)
	var s: Dictionary = sim.structures.items.values().back()
	assert_eq(s["lad"], [0, 5], "elle monte jusqu'au-dessus du mur")
	assert_true(w.ladders.has(Vector3i(30, 12, 29)))
	var path := Pathfinder.find(w, Vector3i(25, 7, 25), Vector3i(30, 12, 30), 6000)
	assert_false(path.is_empty(), "on atteint le haut du mur par l'échelle")
	sim.structures.remove(s["id"])
	assert_true(w.ladders.is_empty(), "échelle démontée")
	assert_true(Pathfinder.find(w, Vector3i(25, 7, 25), Vector3i(30, 12, 30), 6000).is_empty(), "sans échelle : non")


func test_echelle_au_fond_d_un_puits() -> void:
	for y in range(2, 7):  # puits 1 × 1 de 5 de profondeur
		w.set_block(Vector3i(20, y, 20), 0)
	sim.structures.add("ladder", Vector3i(20, 6, 20), true)
	var s: Dictionary = sim.structures.items.values().back()
	assert_eq(s["lad"], [4, 1], "jusqu'au fond, et une case au-dessus du bord")
	var path := Pathfinder.find(w, Vector3i(15, 7, 15), Vector3i(20, 2, 20), 6000)
	assert_false(path.is_empty(), "on descend au fond du puits")
	var l: Lutin = sim.colony.lutins[0]
	l.place_at(Vector3i(20, 4, 20))
	assert_false(LutinGravity.fall(sim.colony, l), "sur l'échelle, on ne tombe pas")


func test_echafaudage_on_y_grimpe() -> void:
	var sc := w.types.num("scaffold")
	for y in range(7, 11):  # tour d'échafaudage de 4 de haut contre un mur de 4
		w.set_block(Vector3i(30, y, 30), sc)
		w.set_block(Vector3i(31, y, 30), w.types.num("stone"))
	assert_true(Pathfinder.walkable(w, Vector3i(30, 9, 30)), "on se tient dans l'échafaudage")
	var path := Pathfinder.find(w, Vector3i(25, 7, 25), Vector3i(31, 11, 30), 6000)
	assert_false(path.is_empty(), "on grimpe jusqu'au haut du mur")
	assert_true(sim.board.add_dig(Vector3i(30, 8, 30)) >= 0, "il se démonte comme un bloc")


func test_revetement_de_toit() -> void:
	var tile := w.types.num("roof_tile_block")
	var plank := w.types.num("plank_block")
	w.set_block(Vector3i(20, 7, 20), plank)
	sim.colony.stock.add("roof_tile", 10)
	assert_eq(Cladding.apply(w, sim.colony.stock, [Vector3i(20, 7, 20)], tile), 1)
	assert_eq(w.cladding.get(Vector3i(20, 7, 20)), tile, "la face du dessus prend les tuiles")
	var d := w.to_dict()
	var w2 := VoxelWorld.new(w.size)
	w2.from_dict(d)
	assert_eq(w2.cladding.get(Vector3i(20, 7, 20)), tile, "sauvegarde aller-retour")
	w.set_block(Vector3i(20, 7, 20), 0)
	assert_false(w.cladding.has(Vector3i(20, 7, 20)), "bloc creusé : revêtement enlevé")
	var mesh := ChunkMesher.build(w, Vector3i(1, 0, 1), 9999, {}, {Vector3i(20, 6, 20): tile})
	assert_true(mesh["faces"] > 0)


func test_pieces_detail() -> void:
	var st := w.types.num("stone")
	for x in range(10, 15):
		for z in range(30, 35):
			w.set_block(Vector3i(x, 10, z), st)
			if x in [10, 14] or z in [30, 34]:
				for y in range(7, 10):
					w.set_block(Vector3i(x, y, z), st)
	sim.structures.add("bed", Vector3i(11, 7, 31), true)
	sim.structures.add("chest", Vector3i(13, 7, 33), true)
	var room := RoomDetector.room_at(w, sim.structures, Vector3i(12, 7, 32))
	var d := RoomReport.details(sim.structures, room)
	assert_eq(d["type"], "bedroom")
	assert_eq(d["beds"], 1)
	assert_true(d["need"].all(func(n: Array) -> bool: return n[1]), "tout ce que demande la chambre est là")
	assert_false(d["next"].is_empty(), "elle pourrait devenir autre chose")


func test_menu_metier() -> void:
	var l: Lutin = sim.colony.lutins[0]
	var ids := JobPicker.choices(l)
	assert_has(ids, l.job)
	assert_has(ids, "hauler")


func test_aucun_objet_en_bloc_gris() -> void:
	for b: Dictionary in DataRegistry.get_table("buildings").get("buildings", []):
		if b.get("zone", false):
			continue
		var m: Node3D = StructuresView.model(str(b["id"]))
		var n := m.find_children("*", "MeshInstance3D", true, false).size()
		var grey := false
		for c in m.find_children("*", "MeshInstance3D", true, false):
			var mat: Material = c.material_override
			if mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_color.to_html(false) == "7a6a58":
				grey = n == 1
		assert_false(grey, "%s n'est pas un bloc gris" % b["id"])
		m.free()
