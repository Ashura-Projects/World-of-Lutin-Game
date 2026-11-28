extends GutTest
## 1.5 : performances. La recherche de chemin rapide donne les mêmes voisins que l'ancienne règle,
## les poches fermées sont détectées tout de suite, la balade ne fait que des pas valides.

var w: VoxelWorld


func before_each() -> void:
	GameClock.configure()
	GameClock.reset(true)
	Rng.set_seed(7)
	GameSetup.reset_defaults()
	w = VoxelWorld.new(Vector3i(48, 16, 48))
	for x in 48:
		for z in 48:
			var h := 2 + int(abs(sin(x * 0.4) * cos(z * 0.3)) * 4.0)
			for y in h:
				w.set_raw(Vector3i(x, y, z), w.types.num("stone"))
			w.set_raw(Vector3i(x, h, z), w.types.num("grass"))
	w.set_raw(Vector3i(10, 8, 10), w.types.num("water"))


## Ancienne règle (1.4) : référence pour vérifier la version rapide.
func _old_neighbors(p: Vector3i) -> Array:
	var out := []
	for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
		var q := p + d
		if Pathfinder.walkable(w, q):
			out.append(q)
		elif Pathfinder.walkable(w, q + Vector3i.UP) and w.types.solid[w.get_block(p + Vector3i.UP)] == 0:
			out.append(q + Vector3i.UP)
		elif Pathfinder.walkable(w, q + Vector3i.DOWN) and w.types.solid[w.get_block(q)] == 0:
			out.append(q + Vector3i.DOWN)
	return out


func test_voisins_identiques_a_l_ancienne_regle() -> void:
	var n := 0
	for x in range(0, 48, 3):
		for z in range(0, 48, 3):
			for y in range(1, 12):
				var p := Vector3i(x, y, z)
				var a: Array = Pathfinder.neighbors(w, p)
				assert_eq(a, _old_neighbors(p), "voisins de %s" % p)
				n += 1
	assert_gt(n, 1000)


func test_chunk_key_negatif() -> void:
	assert_eq(VoxelWorld.chunk_key(Vector3i(-1, 0, 17)), Vector3i(-1, 0, 1))
	assert_eq(VoxelWorld.chunk_key(Vector3i(-16, 31, -17)), Vector3i(-1, 1, -2))


func test_chemin_trouve_et_poche_fermee() -> void:
	var a := Pathfinder.snap(w, Vector3i(5, 8, 5))
	var b := Pathfinder.snap(w, Vector3i(40, 8, 40))
	var path := Pathfinder.find(w, a, b, 20000)
	assert_false(path.is_empty(), "chemin trouvé")
	assert_eq(path[0], a)
	assert_eq(path[-1], b)
	for i in range(1, path.size()):
		assert_true(Pathfinder.neighbors(w, path[i - 1]).has(path[i]), "pas valide")
	# une fosse murée : poche fermée, l'échec est immédiat (sol aplani à la hauteur 3 pour l'essai)
	for x in range(25, 36):
		for z in range(25, 36):
			for y in range(1, 12):
				w.set_block(Vector3i(x, y, z), w.types.num("stone") if y < 3 else 0)
	var top := 3
	for x in range(27, 34):
		for z in range(27, 34):
			for y in range(top, top + 4):
				if x in [27, 33] or z in [27, 33]:
					w.set_block(Vector3i(x, y, z), w.types.num("stone"))
	var inside := Pathfinder.snap(w, Vector3i(30, top, 30))
	assert_gt(NavPocket.pocket_of(w, inside), 0, "l'enclos est une poche fermée")
	var s := PathSearch.new(w, a, inside, 3000, false, 1)
	assert_eq(s.status, PathSearch.Status.FAILED, "échec sans explorer 3000 cases")
	assert_eq(s.visited, 0)
	w.set_block(Vector3i(27, top, 30), 0)  # on ouvre une porte : la poche n'existe plus
	w.set_block(Vector3i(27, top + 1, 30), 0)
	assert_false(Pathfinder.find(w, a, inside, 20000).is_empty(), "chemin par la porte")


func test_balade_pas_valides() -> void:
	var a := Pathfinder.snap(w, Vector3i(20, 8, 20))
	for i in 20:
		var p := Pathfinder.stroll(w, a, Vector3i(-1, -1, -1), 8)
		assert_eq(p[0], a)
		for k in range(1, p.size()):
			assert_true(Pathfinder.neighbors(w, p[k - 1]).has(p[k]))
	var toward := Pathfinder.stroll(w, a, Vector3i(30, 0, 20), 30)
	assert_lt(absi(toward[-1].x - 30), absi(a.x - 30), "attiré vers le but")


func test_fusion_des_pieces_du_lutin() -> void:
	var m := LutinModel.new()
	add_child_autofree(m)
	m.build("hauler")
	var meshes := 0
	for n in m.find_children("*", "MeshInstance3D", true, false):
		if not n.is_queued_for_deletion():
			meshes += 1
	assert_lt(meshes, 10, "pièces fusionnées : %d maillages" % meshes)
	var m2 := LutinModel.new()
	add_child_autofree(m2)
	m2.build("hauler")
	assert_eq(m.body.get_node("merged").mesh, m2.body.get_node("merged").mesh, "maillage partagé (cache)")
