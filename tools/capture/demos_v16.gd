extends RefCounted
## Captures et contrôles de la 1.6 : menus Villages (village, pièces, habitants, ateliers), Gestion › Ateliers,
## Construire › Blocs par familles, sélection de groupe, fiche du lutin, menu Unité, et « v16_overlap » qui ouvre
## chaque fenêtre seule et vérifie qu'elle tient dans la zone libre (ni barres, ni colonne caméra, ni joystick).

const FREE := Rect2(8, 66, 1516, 556)
const JOY := Rect2(1468, 494, 124, 124)


static func run(game: Node, action: String) -> void:
	var hud: Hud = game.hud
	match action:
		"v16_village", "v16_rooms", "v16_people", "v16_shops":
			_house(game)
			var sp := hud.settlements_panel
			sp.visible = true
			sp.open["room:" + str(_room_cell(game))] = true
			var tabs := {"v16_village": "village", "v16_rooms": "rooms", "v16_people": "people", "v16_shops": "shops"}
			sp.show_tab(tabs[action])
		"v16_gestion":
			var c: Vector3i = game.colony.stock.pos
			game.sim.structures.add("sawbench", Pathfinder.snap(game.world, c + Vector3i(4, 0, 2)), true)
			hud.menu_button("Gestion").button_pressed = true
			for s: Dictionary in game.production.stations():
				var d := Structures.def(s["kind"])
				hud.workshops_panel._open["%s — 0/%d poste(s)" % [d.get("name", s["kind"]), int(d.get("staff", 1))]] = true
			hud.workshops_panel.refresh()
		"v16_blocs":
			hud.menu_button("Construire").button_pressed = true
			hud.build_panel._set_group("roof")
		"v16_select":
			hud.group_select.set_mode(true)
			var ids := []
			for l: Lutin in game.colony.lutins:
				ids.append(l.id)
			hud.group_select.ids = ids.slice(0, 4)
			hud.group_select._refresh()
		"v16_sheet":
			hud.show_lutin(game.colony.lutins[0])
		"v16_unit":
			var ls: Array = game.colony.lutins
			var uid: int = game.sim.units.create("Garde", ls[0].id, [ls[1].id, ls[2].id])
			hud.unit_editor.open(uid)
		"v16_overlap":
			_overlap(game)
		"v16_toit":
			_house(game)
			var w: VoxelWorld = game.world
			var c: Vector3i = Pathfinder.snap(w, game.colony.stock.pos + Vector3i(6, 0, -6))
			var slope := ShapeMesh.Shape.SLOPE * 4
			for x in range(-1, 6):  # toit en pente de planches, revêtu de tuiles côté avant seulement
				for k in 3:
					var p := c + Vector3i(x, 4 + k, k)
					w.set_block(p, w.types.num("plank_block"))
					w.set_shape(p, slope)
					if x < 3:
						w.set_cladding(p, w.types.num("roof_tile_block"))
			for y in range(0, 4):  # échafaudage contre le mur
				w.set_block(c + Vector3i(-1, y, 2), w.types.num("scaffold"))
			game.sim.structures.add("roof_finial", c + Vector3i(2, 7, 3), true)
			game.camera.distance = 14.0
			game.camera.pitch = deg_to_rad(25.0)
			game.camera.yaw = 0.5
			game.camera.focus(Vector3(c) + Vector3(2, 2, 2))
		"v16_dbg":
			var sp := hud.settlements_panel
			_house(game)
			for t: String in ["village", "rooms", "people", "rooms"]:
				sp.visible = true
				sp.show_tab(t)
				for k in 4:
					await game.get_tree().process_frame
					print("DBG %s frame %d size %s min %s" % [t, k, sp.size, sp.get_combined_minimum_size()])


## Ouvre chaque fenêtre seule (2 images plus tard on mesure) et écrit « CHEVAUCHE » pour celles qui dépassent.
static func _overlap(game: Node) -> void:
	var hud: Hud = game.hud
	var ls: Array = game.colony.lutins
	var uid: int = game.sim.units.create("Garde", ls[0].id, [ls[1].id])
	_house(game)
	var opens := [
		["Construire", func() -> void: hud.menu_button("Construire").button_pressed = true],
		["Villages", func() -> void: _show(hud.settlements_panel, "village")],
		["Pièces", func() -> void: _show(hud.settlements_panel, "rooms")],
		["Habitants", func() -> void: _show(hud.settlements_panel, "people")],
		["Gestion", func() -> void: hud.menu_button("Gestion").button_pressed = true],
		["Unité", func() -> void: hud.unit_editor.open(uid)],
		["Militaire", func() -> void: hud.menu_button("Militaire").button_pressed = true],
		["Royaume", func() -> void: hud.menu_button("Royaume").button_pressed = true],
		["Commerce", func() -> void: hud.menu_button("Commerce").button_pressed = true],
		["Zones", func() -> void: hud.menu_button("Zones").button_pressed = true],
		["Récolter", func() -> void: hud.menu_button("Récolter").button_pressed = true],
		["Terrain", func() -> void: hud.menu_button("Terrain").button_pressed = true],
		["Lutins", func() -> void: hud.menu_button("Lutins").button_pressed = true],
		["Ressources", func() -> void: hud.categories._choose("@resources")],
		["Statistiques", func() -> void: hud.categories._choose("@stats")],
		["Recherche", func() -> void: hud.categories._choose("@research")],
		["Fiche", func() -> void: hud.show_lutin(ls[0])],
		["Groupe", func() -> void: _group(hud, ls)],
	]
	var tree: SceneTree = game.get_tree()
	var bad := 0
	for o: Array in opens:
		_close_all(hud)
		o[1].call()
		await tree.process_frame
		await tree.process_frame
		await tree.process_frame
		for c in hud.root.get_children():
			if not (c is PanelContainer) or not c.visible or c.size.x < 200:
				continue
			var r := Rect2(c.global_position, c.size)
			var out := not FREE.grow(2).encloses(r)
			var joy := r.intersects(JOY)
			if out or joy:
				bad += 1
				print("CHEVAUCHE %s : %s %s%s" % [o[0], c.name, r, " (joystick)" if joy else ""])
	_close_all(hud)
	print("CONTROLE MENUS : %d chevauchement(s)" % bad)


static func _show(p: SettlementsPanel, t: String) -> void:
	p.visible = true
	p.show_tab(t)


static func _group(hud: Hud, ls: Array) -> void:
	hud.group_select.ids = [ls[0].id, ls[1].id]
	hud.group_select._refresh()


static func _close_all(hud: Hud) -> void:
	for i in 12:
		hud.back()
	hud.group_select.clear()
	for c in hud.root.get_children():
		if c is PanelContainer and c != hud.top.resources_panel.get_parent():
			if c.has_method("refresh") or c is SettlementsPanel or c is UnitEditor:
				c.visible = false


## Petite maison fermée (colombages, toit de tuiles, porte) avec un lit, un coffre et un tableau.
static func _house(game: Node) -> void:
	var w: VoxelWorld = game.world
	var c: Vector3i = Pathfinder.snap(w, game.colony.stock.pos + Vector3i(6, 0, -6))
	var wall := w.types.num("half_timber_block")
	for x in range(0, 5):
		for z in range(0, 5):
			w.set_block(c + Vector3i(x, 3, z), w.types.num("plank_block"))
			w.set_cladding(c + Vector3i(x, 3, z), w.types.num("roof_tile_block"))
			if x in [0, 4] or z in [0, 4]:
				for y in range(0, 3):
					w.set_block(c + Vector3i(x, y, z), wall)
	w.set_block(c + Vector3i(2, 0, 0), 0)
	w.set_block(c + Vector3i(2, 1, 0), 0)
	game.sim.structures.add("door", c + Vector3i(2, 0, 0), true, {"rot": 0})
	game.sim.structures.add("bed", c + Vector3i(1, 0, 3), true)
	game.sim.structures.add("chest", c + Vector3i(3, 0, 3), true)
	game.sim.structures.add("painting_landscape", c + Vector3i(3, 1, 1), true)
	game.sim.structures.add("weathervane", c + Vector3i(2, 4, 2), true)
	game.sim.structures.assign_homes(game.colony)


static func _room_cell(game: Node) -> Vector3i:
	for s: Dictionary in game.sim.structures.items.values():
		if s["kind"] == "bed":
			return s["cell"]
	return Vector3i.ZERO
