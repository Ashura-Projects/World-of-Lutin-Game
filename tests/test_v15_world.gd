extends GutTest
## 1.5 : types de carte (archipel, deux continents, grand fleuve), même graine = même monde, buffles et dindes.


func before_each() -> void:
	GameClock.configure()
	GameClock.reset(true)
	Rng.set_seed(5)
	GameSetup.reset_defaults()


func _water_ratio(layout: String, seed_in: int = 99) -> float:
	var w := VoxelWorld.new(Vector3i(128, 48, 128))
	var g := WorldGenerator.new(w, seed_in)
	g.layout = layout
	g.generate()
	var water := 0
	for x in range(0, 128, 2):
		for z in range(0, 128, 2):
			if (
				g.sea_amount(x, z) > 0.0
				or (layout == "normal" and w.types.liquid[w.get_block(Vector3i(x, 22, z))] == 1)
			):
				water += 1
	return water / float(64 * 64)


func test_archipel_beaucoup_de_mer_et_une_ile_au_centre() -> void:
	var w := VoxelWorld.new(Vector3i(128, 48, 128))
	var g := WorldGenerator.new(w, 7)
	g.layout = "archipelago"
	g.generate()
	assert_gt(_water_ratio("archipelago", 7), 0.45, "surtout de la mer")
	assert_lt(g.sea_amount(64, 64), 0.0, "île de départ au centre")
	assert_gt(g.sea_amount(1, 1), 0.0, "mer au bord de la carte (pirates)")
	var col := w.surface_y(1, 64)
	assert_eq(w.types.liquid[w.get_block(Vector3i(1, col, 64))], 1, "eau en surface au bord")


func test_continents_separes_par_la_mer() -> void:
	var w := VoxelWorld.new(Vector3i(128, 48, 128))
	var g := WorldGenerator.new(w, 3)
	g.layout = "continents"
	g.generate()
	assert_lt(g.sea_amount(25, 64), 0.0, "continent ouest")
	assert_lt(g.sea_amount(103, 64), 0.0, "continent est")
	var sea_middle := 0
	for x in range(50, 78):
		if g.sea_amount(x, 64) > 0.0:
			sea_middle += 1
	assert_gt(sea_middle, 6, "bras de mer au milieu")


func test_grand_fleuve_large_et_navigable() -> void:
	var w := VoxelWorld.new(Vector3i(160, 48, 160))
	var g := WorldGenerator.new(w, 11)
	g.layout = "great_river"
	g.generate()
	var nav := WaterNav.new(w)
	var cols := 0
	for x in range(0, 160, 4):
		for z in 160:
			if nav.fits(Vector2i(x, z), 2):
				cols += 1
				break
	assert_gt(cols, 30, "un navire tient sur presque toute la longueur du fleuve")


func test_meme_graine_meme_carte() -> void:
	var a := VoxelWorld.new(Vector3i(64, 48, 64))
	var ga := WorldGenerator.new(a, 21)
	ga.layout = "archipelago"
	ga.generate()
	var b := VoxelWorld.new(Vector3i(64, 48, 64))
	var gb := WorldGenerator.new(b, 21)
	gb.layout = "archipelago"
	gb.generate()
	assert_eq(ga.fingerprint(), gb.fingerprint())


func test_buffles_et_dindes() -> void:
	for k: String in ["buffalo", "turkey"]:
		var d := DataRegistry.find("animals", "animals", k)
		assert_false(d.is_empty(), k)
		assert_gt(int(d["drop"]["meat"]), 0)
	assert_gt(int(DataRegistry.find("animals", "animals", "buffalo")["hp"]), 50, "le buffle est costaud")
	assert_not_null(autofree(FaunaView.model("buffalo")))
	assert_not_null(autofree(WildModels.build("turkey")))
	var w := VoxelWorld.new(Vector3i(96, 24, 96))
	for x in 96:
		for z in 96:
			w.set_raw(Vector3i(x, 0, z), w.types.num("stone"))
			w.set_raw(Vector3i(x, 1, z), w.types.num("grass"))
	var f := Fauna.new(w)
	f.populate(["buffalo", "turkey"], Vector3i(48, 2, 48), 5.0)
	var kinds := {}
	for a: Dictionary in f.animals:
		kinds[a["kind"]] = true
	assert_true(kinds.has("buffalo") and kinds.has("turkey"), "troupeaux sur la carte")
