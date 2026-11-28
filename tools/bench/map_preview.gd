extends Node
## Aperçu vu du dessus de chaque type de carte (1.5) : build/captures/v15_carte_<type>.png
## Usage : godot --headless res://tools/bench/map_preview.tscn

var _done := false


func _process(_d: float) -> void:
	if _done:
		return
	_done = true
	GameSetup.map_size = "medium"
	for lay: String in ["normal", "archipelago", "continents", "great_river"]:
		var w := VoxelWorld.new(GameSetup.map_dims())
		var gen := WorldGenerator.new(w, 4242)
		gen.layout = lay
		var t0 := Time.get_ticks_msec()
		gen.generate()
		var img := Image.create(w.size.x, w.size.z, false, Image.FORMAT_RGB8)
		var water := 0
		for x in w.size.x:
			for z in w.size.z:
				var y := w.size.y - 1
				while y > 0 and w.get_block(Vector3i(x, y, z)) == 0:
					y -= 1
				var b := str(DataRegistry.block(w.get_block(Vector3i(x, y, z))).get("id", ""))
				var c := {
					"water": Color("3a6a9a"), "sand": Color("d8c890"), "grass": Color("6a9a4a"), "snow": Color.WHITE
				}
				var col: Color = c.get(b, Color("8a8a8a"))
				if b == "water":
					water += 1
				img.set_pixel(x, z, col.darkened(clampf((40.0 - y) / 60.0, 0.0, 0.4)) if b != "water" else col)
		DirAccess.make_dir_recursive_absolute("res://build/captures")
		img.save_png("res://build/captures/v15_carte_%s.png" % lay)
		print("CARTE %s eau=%d%% %d ms" % [lay, 100 * water / (w.size.x * w.size.z), Time.get_ticks_msec() - t0])
	get_tree().quit()
