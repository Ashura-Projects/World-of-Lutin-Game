extends GutTest
## 1.4.2 : gravité des lutins, sélection sous le curseur d'étage, menu Construire › Pièces.

var w: VoxelWorld


func before_each() -> void:
	GameClock.configure()
	GameClock.reset(true)
	Rng.set_seed(5)
	w = VoxelWorld.new(Vector3i(24, 24, 24))
	var stone := w.types.num("stone")
	for x in 24:
		for z in 24:
			for y in 6:
				w.set_raw(Vector3i(x, y, z), stone)


func _colony() -> Colony:
	var c := Colony.new(w)
	c.spawn_start(Vector3i(12, 6, 12), 1)
	return c


func test_le_lutin_tombe_quand_on_creuse_sous_lui() -> void:
	var c := _colony()
	var l: Lutin = c.lutins[0]
	l.place_at(Vector3i(12, 6, 12))
	for y in range(2, 6):  # trou de 4 blocs sous ses pieds
		w.set_raw(Vector3i(12, y, 12), 0)
	assert_false(Pathfinder.walkable(w, l.cell), "plus de sol")
	for i in 30:
		c.tick()
	assert_eq(l.cell, Vector3i(12, 2, 12), "il est tombé au fond du trou")
	assert_almost_eq(l.pos.y, 2.0, 0.01)


func test_la_chute_prend_du_temps() -> void:
	var c := _colony()
	var l: Lutin = c.lutins[0]
	l.place_at(Vector3i(12, 6, 12))
	for y in range(2, 6):
		w.set_raw(Vector3i(12, y, 12), 0)
	c.tick()
	assert_true(l.pos.y < 6.0 and l.pos.y > 2.0, "en l'air pendant la chute")


func test_emmure_remonte() -> void:
	var c := _colony()
	var l: Lutin = c.lutins[0]
	l.place_at(Vector3i(12, 6, 12))
	w.set_raw(Vector3i(12, 6, 12), w.types.num("stone"))
	c.tick()
	assert_eq(l.cell, Vector3i(12, 7, 12), "remis debout sur le bloc posé")


func test_pas_de_chute_au_sol() -> void:
	var c := _colony()
	var l: Lutin = c.lutins[0]
	l.place_at(Vector3i(12, 6, 12))
	assert_false(LutinGravity.fall(c, l))


func test_rayon_ignore_le_dessus_de_la_coupe() -> void:
	# sous-sol : plafond plein à y=5, pièce vide à y=2..4
	for x in range(8, 14):
		for z in range(8, 14):
			for y in range(2, 5):
				w.set_raw(Vector3i(x, y, z), 0)
	var o := Vector3(10.5, 20.0, 10.5)
	var down := Vector3(0, -1, 0)
	assert_eq(VoxelRaycast.cast(w, o, down)["pos"], Vector3i(10, 5, 10), "sans coupe : le plafond")
	assert_eq(VoxelRaycast.cast(w, o, down, 300.0, 5)["pos"], Vector3i(10, 1, 10), "coupe : le sol du sous-sol")


func test_objet_sous_la_coupe_selectionnable() -> void:
	var st := Structures.new()
	var id: int = st.add("chest", Vector3i(10, 2, 10), true)
	var top: int = st.add("chest", Vector3i(10, 6, 10), true)
	var o := Vector3(10.5, 20.0, 10.5)
	assert_eq(int(st.pick_ray(o, Vector3.DOWN)["id"]), top, "sans coupe : l'objet du dessus")
	assert_eq(int(st.pick_ray(o, Vector3.DOWN, 400.0, 5)["id"]), id, "coupe : l'objet du sous-sol")


func test_menu_pieces_salle_du_trone() -> void:
	var rooms: Dictionary = DataRegistry.get_table("rooms")
	var throne: Dictionary = {}
	for r: Dictionary in rooms["room_types"]:
		if r["id"] == "throne_room":
			throne = r
	var ids := []
	for b: Dictionary in RoomsMenu.items_for(throne, rooms["menu"]):
		ids.append(b["id"])
	assert_has(ids, "throne")
	assert_has(ids, "banner_wall")
	assert_has(ids, "door")


func test_menu_pieces_chaque_piece_a_des_objets() -> void:
	var rooms: Dictionary = DataRegistry.get_table("rooms")
	for r: Dictionary in rooms["room_types"]:
		for n: Array in RoomsMenu.needs(r):
			if n[0] == "stained_glass":
				continue
			var found := RoomsMenu.items_for(r, rooms["menu"]).any(
				func(b: Dictionary) -> bool: return Array(b.get("tags", [])).has(n[0])
			)
			assert_true(found, "%s : un objet « %s » à poser" % [r["id"], n[0]])
			assert_true(rooms["menu"]["tag_names"].has(n[0]), "nom français du tag %s" % n[0])


func test_tentes_pas_dans_les_pieces() -> void:
	var rooms: Dictionary = DataRegistry.get_table("rooms")
	for r: Dictionary in rooms["room_types"]:
		for b: Dictionary in RoomsMenu.items_for(r, rooms["menu"]):
			assert_false(str(b["id"]).begins_with("tent"), "pas de tente dans %s" % r["id"])
