class_name SettlementRooms
extends RefCounted
## Onglet Pièces du menu Villages (1.6, affectation en 1.6.1). En haut : filtre par type, puis « Affecter une
## pièce » (choisir le type, toucher la pièce sur la carte). Une ligne par pièce : type (ou « en préparation »),
## taille, lits, occupants, affectation en menu déroulant (Auto = selon ses objets), « Voir ». « ▸ » déplie le
## détail : objets, ce que demande son affectation (✓ / ✗), ce qui manque avec « Poser les meubles qui
## manquent » (ouvre Construire › Pièces sur ce type), bonus, décoration, ce qu'elle pourrait devenir.

static var pending_type: String = "garrison"  # type choisi pour « Affecter une pièce sur la carte »


static func room_types() -> Array:
	var out := []
	for r: Dictionary in DataRegistry.get_table("rooms").get("room_types", []):
		if r["id"] != "empty":
			out.append([str(r["id"]), str(r["name"])])
	return out


static func fill(p: SettlementsPanel, body: VBoxContainer, e: Dictionary) -> void:
	if e.is_empty():
		UiTable.note(body, "Aucun village.")
		return
	var game: Node = p.game
	var rooms: Array = p.st().rooms(e)
	var types := [["", "Toutes les pièces"]]
	var seen := {}
	for r: Dictionary in rooms:
		if not seen.has(r["type"]):
			seen[r["type"]] = true
			types.append([r["type"], str(DataRegistry.find("rooms", "room_types", r["type"]).get("name", r["type"]))])
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	body.add_child(top)
	top.add_child(UiTable.dropdown(types, p.f_room, func(v: Variant) -> void: _filter(p, str(v)), 260))
	var lab := Label.new()
	lab.text = "Affecter :"
	top.add_child(lab)
	top.add_child(UiTable.dropdown(room_types(), pending_type, func(v: Variant) -> void: _pending(str(v)), 240))
	top.add_child(UiTable.button("Toucher la pièce sur la carte…", func() -> void: _pick_on_map(p), 330))
	(
		UiTable
		. note(
			body,
			(
				(
					"%d pièce(s). Une pièce = un volume fermé (murs, toit, porte). Affectez-la : elle prendra ce rôle dès que"
					+ " ses meubles seront posés (la liste de ce qui manque est dans le détail ▸)."
				)
				% rooms.size()
			)
		)
	)
	UiTable.header(
		body,
		[["", 46], ["Pièce", 230], ["Taille", 80], ["Lits", 50], ["Occupants", 250], ["Affectation", 230], ["", 90]]
	)
	var i := 0
	for r: Dictionary in rooms:
		if p.f_room != "" and r["type"] != p.f_room:
			continue
		var cell := _any_cell(r)
		var room := RoomDetector.room_at(game.world, game.structures, cell)
		if room.is_empty():
			continue
		var d := RoomReport.details(game.structures, room)
		var who := []
		for b: Dictionary in r["beds"]:
			for l: Lutin in game.colony.lutins:
				if l.home == b["cell"]:
					who.append(l.name)
		var key := "room:%s" % str(cell)
		var opened: bool = p.open.get(key, false)
		var fold := UiTable.button("▾" if opened else "▸", func() -> void: _toggle(p, key), 46)
		var marks := [["", "Automatique"]] + room_types()
		var cur := str(room.get("mark", ""))
		var mark_cell: Vector3i = room.get("mark_cell", cell)
		var cells: Dictionary = room["cells"]
		var dd := UiTable.dropdown(marks, cur, func(v: Variant) -> void: _mark(p, mark_cell, str(v), cells), 230)
		UiTable.row(
			body,
			[
				[fold, 46],
				[d["name"], 230],
				["%d cases" % d["size"], 80],
				[str(d["beds"]), 50],
				[", ".join(who) if not who.is_empty() else "—", 250],
				[dd, 230],
				[UiTable.button("Voir", func() -> void: game.camera.focus(Vector3(cell))), 90]
			],
			i
		)
		if opened:
			_detail(p, body, d)
		i += 1


static func _detail(p: SettlementsPanel, body: VBoxContainer, d: Dictionary) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 56)
	m.add_child(box)
	body.add_child(m)
	var items: Dictionary = d["items"]
	var lines := []
	if d["mark"] != "":
		var mname := str(DataRegistry.find("rooms", "room_types", d["mark"]).get("name", d["mark"]))
		if d["missing"].is_empty():
			lines.append(["Affectation", "%s — prête ✓" % mname])
		else:
			lines.append(["Affectation", "%s — il manque : %s" % [mname, ", ".join(d["missing"])]])
	lines.append(
		[
			"Objets",
			(
				", ".join(items.keys().map(func(k: String) -> String: return "%s ×%d" % [k, items[k]]))
				if not items.is_empty()
				else "aucun"
			)
		]
	)
	lines.append(
		[
			"Il faut",
			(
				"  ".join(Array(d["need"]).map(func(n: Array) -> String: return ("✓ " if n[1] else "✗ ") + str(n[0])))
				if not d["need"].is_empty()
				else "rien de spécial"
			)
		]
	)
	lines.append(["Bonus", ", ".join(d["bonus"]) if not d["bonus"].is_empty() else "aucun"])
	lines.append(["Décoration", "%d objet(s) décoratif(s) : moral %+d" % [d["decor"], d["decor_mood"]]])
	if d["mark"] == "":
		for nx: Array in d["next"]:
			lines.append(["Peut devenir", "%s — il manque %s" % [nx[0], nx[1]]])
	for i in lines.size():
		var lab := Label.new()
		lab.text = str(lines[i][1])
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.add_theme_font_size_override("font_size", 15)
		UiTable.row(box, [[lines[i][0], 150], [lab, 820]], i + 1)
	if d["mark"] != "" and not d["missing"].is_empty():
		var mk: String = d["mark"]
		box.add_child(UiTable.button("Poser les meubles qui manquent", func() -> void: _furnish(p, mk), 360))


static func _any_cell(r: Dictionary) -> Vector3i:
	if not Array(r["beds"]).is_empty():
		return r["beds"][0]["cell"]
	for c: Vector3i in r["cells"]:
		return c
	return Vector3i.ZERO


static func _toggle(p: SettlementsPanel, key: String) -> void:
	p.open[key] = not p.open.get(key, false)
	p.refresh()


static func _filter(p: SettlementsPanel, t: String) -> void:
	p.f_room = t
	p.refresh()


static func _pending(t: String) -> void:
	pending_type = t


static func _mark(p: SettlementsPanel, cell: Vector3i, t: String, cells: Dictionary) -> void:
	p.game.structures.mark_room(cell, t, cells)
	p.refresh()


## Affecter une pièce : on ferme le menu, on touche le sol dans la pièce, puis le menu revient sur l'onglet Pièces.
static func _pick_on_map(p: SettlementsPanel) -> void:
	p.visible = false
	var t := pending_type
	p.game.hud.windows.pick_cell(
		"Touchez le sol à l'intérieur de la pièce", func(c: Vector3i) -> void: _picked(p, c, t)
	)


static func _picked(p: SettlementsPanel, cell: Vector3i, t: String) -> void:
	var game: Node = p.game
	var r := RoomDetector.room_at(game.world, game.structures, cell)
	if r.is_empty():
		EventBus.alert.emit("alerte", "Ce n'est pas une pièce fermée (murs, toit et porte tout autour).")
	else:
		game.structures.mark_room(cell, t, r["cells"])
		var name := str(DataRegistry.find("rooms", "room_types", t).get("name", t))
		EventBus.alert.emit("info", "Pièce affectée : %s. Posez ses meubles pour qu'elle prenne ce rôle." % name)
		p.open["room:%s" % str(cell)] = true
	p.visible = true
	p.show_tab("rooms")


## Ouvre Construire › Pièces sur le type affecté : les meubles qu'il faut sont listés.
static func _furnish(p: SettlementsPanel, t: String) -> void:
	p.visible = false
	var hud: Hud = p.game.hud
	hud.menu_button("Construire").button_pressed = true
	RoomsMenu.open_room = t
	hud.build_panel.show_category("rooms")


## Dans la fiche d'un objet : la pièce où il se trouve (type ou « en préparation ») et « Gérer la pièce ».
static func room_line(dlg: ObjectDialog, s: Dictionary) -> void:
	var game: Node = dlg.game
	var room := RoomDetector.room_at(game.world, game.structures, s["cell"])
	if room.is_empty():
		return
	var d := RoomReport.details(game.structures, room)
	var row := dlg._row()
	var lab := Label.new()
	lab.text = "Pièce : %s" % d["name"]
	lab.add_theme_color_override("font_color", UiStyle.GOLD)
	lab.custom_minimum_size = Vector2(300, 0)
	row.add_child(lab)
	var cell: Vector3i = s["cell"]
	dlg._button(row, "Gérer la pièce", func() -> void: open_room(game, cell), 220)


## Ouvre Villages › Pièces, sur le village de cette case, la pièce dépliée.
static func open_room(game: Node, cell: Vector3i) -> void:
	var p: SettlementsPanel = game.hud.settlements_panel
	game.hud.object_dialog.visible = false
	var e: Dictionary = game.sim.settlements.at(cell)
	if not e.is_empty():
		p.selected = int(e["id"])
	for r: Dictionary in game.sim.settlements.rooms(e) if not e.is_empty() else []:
		if r["cells"].has(cell) or r["cells"].has(cell + Vector3i.UP):
			p.open["room:%s" % str(_any_cell(r))] = true
	p.visible = true
	p.show_tab("rooms")
