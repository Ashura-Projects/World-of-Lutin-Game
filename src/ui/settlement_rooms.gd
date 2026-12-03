class_name SettlementRooms
extends RefCounted
## Onglet Pièces du menu Villages (1.6) : filtre par type (menu déroulant), une ligne par pièce (type, taille,
## lits, occupants, état), « ▸ » déplie le détail : objets, ce que demande la pièce (✓ / ✗), bonus, décoration,
## et ce qu'elle pourrait devenir avec un ou deux objets de plus.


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
	top.add_theme_constant_override("separation", 10)
	body.add_child(top)
	top.add_child(UiTable.dropdown(types, p.f_room, func(v: Variant) -> void: _filter(p, str(v)), 300))
	var info := Label.new()
	info.text = (
		"%d pièce(s). Une pièce = un volume fermé (murs, toit, porte) ; son type dépend de ses objets." % rooms.size()
	)
	info.add_theme_color_override("font_color", UiStyle.TXT_D)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(720, 0)
	top.add_child(info)
	UiTable.header(
		body, [["", 46], ["Pièce", 220], ["Taille", 90], ["Lits", 70], ["Occupants", 380], ["Moral", 90], ["", 90]]
	)
	var i := 0
	for r: Dictionary in rooms:
		if p.f_room != "" and r["type"] != p.f_room:
			continue
		var room := RoomDetector.room_at(game.world, game.structures, _any_cell(r))
		if room.is_empty():
			continue
		var d := RoomReport.details(game.structures, room)
		var who := []
		for b: Dictionary in r["beds"]:
			for l: Lutin in game.colony.lutins:
				if l.home == b["cell"]:
					who.append(l.name)
		var key := "room:%s" % str(_any_cell(r))
		var opened: bool = p.open.get(key, false)
		var fold := UiTable.button("▾" if opened else "▸", func() -> void: _toggle(p, key), 46)
		var cell := _any_cell(r)
		var mood := 0
		for bn: String in d["bonus"]:
			if bn.begins_with("moral"):
				mood += int(bn.split(" ")[1])
		UiTable.row(
			body,
			[
				[fold, 46],
				[d["name"], 220],
				["%d cases" % d["size"], 90],
				[str(d["beds"]), 70],
				[", ".join(who) if not who.is_empty() else "—", 380],
				["%+d" % (mood + int(d["decor_mood"])), 90],
				[UiTable.button("Voir", func() -> void: game.camera.focus(Vector3(cell))), 90]
			],
			i
		)
		if opened:
			_detail(body, d)
		i += 1


static func _detail(body: VBoxContainer, d: Dictionary) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 56)
	m.add_child(box)
	body.add_child(m)
	var items: Dictionary = d["items"]
	var lines := [
		[
			"Objets",
			(
				", ".join(items.keys().map(func(k: String) -> String: return "%s ×%d" % [k, items[k]]))
				if not items.is_empty()
				else "aucun"
			)
		],
		[
			"Il faut",
			(
				"  ".join(Array(d["need"]).map(func(n: Array) -> String: return ("✓ " if n[1] else "✗ ") + str(n[0])))
				if not d["need"].is_empty()
				else "rien de spécial"
			)
		],
		["Bonus", ", ".join(d["bonus"]) if not d["bonus"].is_empty() else "aucun"],
		["Décoration", "%d objet(s) décoratif(s) : moral %+d" % [d["decor"], d["decor_mood"]]],
	]
	for nx: Array in d["next"]:
		lines.append(["Peut devenir", "%s — il manque %s" % [nx[0], nx[1]]])
	for i in lines.size():
		var lab := Label.new()
		lab.text = str(lines[i][1])
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.add_theme_font_size_override("font_size", 15)
		UiTable.row(box, [[lines[i][0], 150], [lab, 820]], i + 1)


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
