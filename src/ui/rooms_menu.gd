class_name RoomsMenu
extends RefCounted
## Construire › Pièces (1.4.2) : un bouton par sorte de pièce (data/rooms.json) ; le toucher déroule
## ce qu'il faut pour que la pièce soit reconnue (« Il faut : 1 trône, 1 fanion… ») et les boutons des
## objets qui conviennent (tous les objets portant le bon tag), plus les portes. Le menu Meubles reste entier.

static var open_room: String = ""  # pièce déroulée


static func fill(panel: BuildPanel, parent: Container) -> void:
	var cfg := DataRegistry.get_table("rooms")
	for r: Dictionary in cfg.get("room_types", []):
		if Array(r.get("requires", [])).is_empty() and not r.has("requires_any_tag"):
			continue  # « Pièce vide » : rien à poser
		var id := str(r["id"])
		var b := Button.new()
		b.text = ("▾ " if id == open_room else "▸ ") + str(r["name"])
		b.custom_minimum_size = Vector2(230, 56)
		b.add_theme_font_size_override("font_size", 17)
		if id == open_room:
			b.add_theme_stylebox_override("normal", UiStyle.box(UiStyle.BLOOD, UiStyle.GOLD))
		b.pressed.connect(_toggle.bind(panel, id))
		parent.add_child(b)
		if id == open_room:
			var box := _details(panel, r, cfg.get("menu", {}))
			parent.add_child(box)
			var sc := parent.get_parent() as ScrollContainer
			if sc != null:  # le déroulé est amené à l'écran dès qu'il est placé
				panel.get_tree().create_timer(0.08).timeout.connect(_reveal.bind(sc, box))


## Fait défiler jusqu'au déroulé de la pièce (son nom est rappelé en tête).
static func _reveal(sc: ScrollContainer, box: Control) -> void:
	if is_instance_valid(sc) and is_instance_valid(box):
		sc.scroll_vertical = maxi(0, int(box.position.y) - 70)


static func _toggle(panel: BuildPanel, id: String) -> void:
	open_room = "" if open_room == id else id
	panel.show_category("rooms")


## Ce qu'il faut (tags et nombres) : [[tag, nombre], …] dans l'ordre des règles.
static func needs(r: Dictionary) -> Array:
	var out := []
	for t: String in r.get("requires", []):
		var n := 1
		if t == "bed":
			n = maxi(1, int(r.get("min_beds", 1)))
		out.append([t, n])
	if r.has("requires_any_tag"):
		out.append([str(r["requires_any_tag"]), 1])
	var counts: Dictionary = r.get("min_counts", {})
	for t: String in counts:
		out.append([t, int(counts[t])])
	return out


## Objets proposés pour une pièce : ceux qui portent un des tags demandés, puis les « extra » (portes).
static func items_for(r: Dictionary, menu: Dictionary) -> Array:
	var tags := []
	for n: Array in needs(r):
		tags.append(n[0])
	var exclude: Array = menu.get("exclude", [])
	var out := []
	var all: Array = DataRegistry.get_table("buildings").get("buildings", [])
	for t: String in tags:
		for b: Dictionary in all:
			if b.get("hidden", false) or exclude.has(b["id"]) or out.has(b):
				continue
			if Array(b.get("tags", [])).has(t):
				out.append(b)
	for id: String in menu.get("extra", []):
		for b: Dictionary in all:
			if b["id"] == id and not out.has(b):
				out.append(b)
	return out


static func _details(panel: BuildPanel, r: Dictionary, menu: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(1180, 0)  # pleine largeur : le déroulé passe sous le bouton
	var names: Dictionary = menu.get("tag_names", {})
	var parts := []
	for n: Array in needs(r):
		parts.append("%d %s" % [n[1], names.get(n[0], n[0])])
	var maxb := int(r.get("max_beds", 0))
	var txt := "▾ %s — il faut : %s." % [r["name"], ", ".join(parts)]
	if maxb > 0:
		txt += " Au plus %d lit(s)." % maxb
	txt += "  " + str(menu.get("hint", ""))
	var lab := Label.new()
	lab.text = txt
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.add_theme_font_size_override("font_size", 16)
	lab.add_theme_color_override("font_color", UiStyle.GOLD)
	box.add_child(lab)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	box.add_child(flow)
	for b: Dictionary in items_for(r, menu):
		panel.add_object_choice(b, flow)
	for n: Array in needs(r):
		if n[0] == "stained_glass":  # le vitrail est une fenêtre : raccourci vers Fenêtres › Vitrail
			var w := Button.new()
			w.text = "Vitrail\n(fenêtre dans un mur)"
			w.custom_minimum_size = Vector2(230, 66)
			w.add_theme_font_size_override("font_size", 15)
			w.pressed.connect(panel.open_stained_glass)
			flow.add_child(w)
	return box
