extends GutTest
## 1.5.1 : modèles du port (plus de blocs gris), zone portuaire extensible (≥ 20 % d'eau, ≤ 50 × 50 à terre),
## bâtiments du port seulement dedans, pièce Capitainerie (table des cartes + bureau du capitaine).

var sim: GameSim
var w: VoxelWorld


func before_each() -> void:
	GameClock.configure()
	GameClock.reset(true)
	Rng.set_seed(151)
	GameSetup.reset_defaults()
	w = VoxelWorld.new(Vector3i(128, 16, 96))
	for x in 128:
		for z in 96:
			w.set_raw(Vector3i(x, 0, z), w.types.num("stone"))
			if x < 60:
				for y in range(1, 4):
					w.set_raw(Vector3i(x, y, z), w.types.num("stone"))
				w.set_raw(Vector3i(x, 4, z), w.types.num("grass"))
			else:
				for y in range(1, 4):
					w.set_raw(Vector3i(x, y, z), w.types.num("water"))
	sim = GameSim.new(w)
	sim.colony.spawn_start(Vector3i(30, 5, 48), 4)


func test_plus_de_bloc_gris_pour_le_port() -> void:
	for k: String in ["shipyard", "sail_loft", "ropewalk", "bollard", "dock_crane", "chart_table", "captain_desk"]:
		var m := HarborModels.build(k)
		assert_not_null(m, "modèle pour %s" % k)
		assert_gt(m.find_children("*", "MeshInstance3D", true, false).size(), 5, "%s : modèle détaillé" % k)
		m.free()


func test_zone_portuaire_regles() -> void:
	var z := sim.ports.zone()
	assert_ne(z.add_rect(Vector2i(40, 40), Vector2i(50, 50)), "", "tout à terre : refusé (pas d'eau)")
	assert_eq(z.add_rect(Vector2i(50, 40), Vector2i(64, 50)), "", "à cheval sur la rive : accepté")
	assert_eq(z.add_rect(Vector2i(45, 40), Vector2i(50, 50)), "", "agrandie vers la terre en la touchant")
	assert_ne(z.add_rect(Vector2i(20, 40), Vector2i(45, 50)), "", "trop de terre : moins de 20 % d'eau")
	assert_ne(z.add_rect(Vector2i(5, 5), Vector2i(8, 8)), "", "un rectangle qui ne touche pas : refusé")
	assert_ne(z.add_rect(Vector2i(50, 0), Vector2i(64, 60)), "", "plus de 50 de long à terre : refusé")
	var dict := z.to_dict()
	var z2 := HarborZone.new(w, sim.ships.nav)
	z2.from_dict(dict)
	assert_eq(z2.cols.size(), z.cols.size(), "sauvegarde aller-retour")


func test_batiments_du_port_dans_la_zone() -> void:
	var z := sim.ports.zone()
	assert_false(z.allows("ropewalk", Vector3i(55, 5, 45)), "hors zone : refusé")
	assert_true(z.allows("table", Vector3i(5, 5, 5)), "un meuble ordinaire : partout")
	z.add_rect(Vector2i(50, 40), Vector2i(64, 50))
	assert_true(z.allows("ropewalk", Vector3i(52, 5, 45)), "dans la zone : accepté")


func test_capitainerie_piece() -> void:
	assert_eq(RoomDetector.room_type(["chart_table", "table", "captain_desk", "storage"]), "harbor_room")
	sim.ports.zone().add_rect(Vector2i(40, 40), Vector2i(64, 52))
	var st := w.types.num("stone")
	for x in range(44, 49):  # pièce fermée 3 × 3 à l'intérieur, toit à y = 8
		for z in range(44, 49):
			w.set_block(Vector3i(x, 8, z), st)
			if x in [44, 48] or z in [44, 48]:
				for y in range(5, 8):
					w.set_block(Vector3i(x, y, z), st)
	sim.structures.add("chart_table", Vector3i(45, 5, 45), true)
	sim.structures.add("captain_desk", Vector3i(47, 5, 47), true)
	sim.ports.invalidate()
	assert_false(sim.ports.player_port().is_empty(), "la pièce Capitainerie ouvre le port")
	sim.ports.zone().remove_rect(Vector2i(40, 40), Vector2i(64, 52))
	sim.ports.invalidate()
	assert_true(sim.ports.player_port().is_empty(), "hors de la zone portuaire : pas de port")
