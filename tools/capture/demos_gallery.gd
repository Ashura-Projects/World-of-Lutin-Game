extends RefCounted
## Galerie des modèles (1.5.1) : une page de bâtiments et objets posés côte à côte sur un sol plat, vue proche.
## Action « galerie:N » (page N, 8 objets par page) ou « galerie:id1,id2,… ».

const PER_PAGE := 8


static func run(game: Node, action: String) -> void:
	var arg := action.substr(8)
	if arg == "blocs":
		_blocks(game)
		return
	if arg == "mur":
		_wall(game)
		return
	var ids := []
	var solo := arg.begins_with("solo:")
	if solo:
		ids = [arg.substr(5)]
	elif arg.is_valid_int():
		var all := []
		for b: Dictionary in DataRegistry.get_table("buildings").get("buildings", []):
			if not b.get("hidden", false) and not b.get("zone", false):
				all.append(str(b["id"]))
		ids = all.slice(int(arg) * PER_PAGE, (int(arg) + 1) * PER_PAGE)
	else:
		ids = Array(arg.split(","))
	var w: VoxelWorld = game.world
	var c: Vector3i = game.colony.stock.pos + Vector3i(0, 0, -14)
	var grass := w.types.num("grass")
	for x in range(-14, 15):
		for z in range(-6, 7):
			for y in range(-3, 10):
				var p := c + Vector3i(x, y, z)
				w.set_block(p, grass if y < 0 else 0)

	for dict: Dictionary in [game.flora.trees, game.flora.bushes, game.flora.herbs]:  # plus d'arbres autour
		for p: Vector3i in dict.keys():
			if absi(p.x - c.x) < 24 and absi(p.z - c.z) < 20:
				dict.erase(p)
	game.flora.changed.emit("tree")
	if solo:
		game.sim.structures.add(str(ids[0]), c, true, {"rot": int(OS.get_environment("GAL_ROT"))})
		game.camera.distance = 7.5
		game.camera.pitch = deg_to_rad(24.0)
		game.camera.yaw = 0.5
		game.camera.focus(Vector3(c) + Vector3(1.0, 0.8, 0.5))
		return
	for i in ids.size():
		var cell := c + Vector3i(-12 + (i % 4) * 7, 0, -3 + (i / 4) * 6)
		game.sim.structures.add(str(ids[i]), cell, true, {"rot": 2})
		var lab := Label3D.new()
		lab.text = _name(str(ids[i]))
		lab.font_size = 64
		lab.pixel_size = 0.006
		lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lab.position = Vector3(cell) + Vector3(1.0, 3.4, 1.0)
		game.add_child(lab)
	game.camera.distance = 22.0
	game.camera.pitch = deg_to_rad(32.0)
	game.camera.yaw = 0.0
	game.camera.focus(Vector3(c) + Vector3(0, 0, 0))


static func _name(id: String) -> String:
	for b: Dictionary in DataRegistry.get_table("buildings").get("buildings", []):
		if b["id"] == id:
			return str(b["name"])
	return id


## Murets de chaque bloc de construction (2 de haut, 2 de large), pour juger les textures de près.
static func _blocks(game: Node) -> void:
	var w: VoxelWorld = game.world
	var c: Vector3i = game.colony.stock.pos + Vector3i(-12, 0, -10)
	var list := []
	for b: Dictionary in DataRegistry.get_table("blocks").get("blocks", []):
		if b.has("cost") and not b.get("surface", false) and b.has("group"):
			list.append(int(b["num"]))
	for dict: Dictionary in [game.flora.trees, game.flora.bushes, game.flora.herbs]:
		for p: Vector3i in dict.keys():
			if absi(p.x - c.x - 12) < 26 and absi(p.z - c.z) < 14:
				dict.erase(p)
	game.flora.changed.emit("tree")
	for x in range(-2, 28):
		for z in range(-6, 8):
			for y in range(0, 8):
				w.set_block(c + Vector3i(x, y, z), 0)
			w.set_block(c + Vector3i(x, -1, z), w.types.num("grass"))
	for i in list.size():
		var base := c + Vector3i((i % 13) * 2, 0, (i / 13) * 3)
		for dx in 2:
			for dy in 2:
				w.set_block(base + Vector3i(dx, dy, 0), list[i])
	game.camera.distance = 18.0
	game.camera.pitch = deg_to_rad(28.0)
	game.camera.yaw = PI
	game.camera.focus(Vector3(c) + Vector3(13, 1, 3))


## Mur de briques blanches avec tous les décors muraux, détails de façade et une échelle, vus de face.
static func _wall(game: Node) -> void:
	_blocks(game)
	var w: VoxelWorld = game.world
	var c: Vector3i = game.colony.stock.pos + Vector3i(-12, 0, -10)
	for x in range(-2, 28):
		for z in range(-6, 8):
			for y in range(0, 8):
				w.set_block(c + Vector3i(x, y, z), 0)
	var wb := w.types.num("white_brick_block")
	for x in range(0, 26):
		for y in range(0, 5):
			w.set_block(c + Vector3i(x, y, 1), wb)
	var kinds := []
	for b: Dictionary in DataRegistry.get_table("buildings").get("buildings", []):
		var t: Array = b.get("tags", [])
		if t.has("wall_decor") or t.has("facade"):
			kinds.append(str(b["id"]))
	for i in kinds.size():
		game.sim.structures.add(kinds[i], c + Vector3i(1 + (i % 13) * 2, 1 + (i / 13) * 2, 0), true)
	game.camera.distance = 17.0
	game.camera.pitch = deg_to_rad(12.0)
	game.camera.yaw = PI
	game.camera.focus(Vector3(c) + Vector3(13, 2.2, 0))
