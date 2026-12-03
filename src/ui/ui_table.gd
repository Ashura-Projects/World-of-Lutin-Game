class_name UiTable
extends RefCounted
## Briques d'interface « organisées » (1.6) : sections repliables (▸ / ▾ titre (nombre)), en-têtes de colonnes,
## lignes de tableau à colonnes fixes et fond alterné, menu déroulant simple. Utilisé par les menus Village,
## Pièces, Habitants et Gestion pour remplacer les lignes de texte en vrac.

const ROW_H := 42


## Section repliable : renvoie la boîte de contenu (vide et cachée si la section est fermée).
## `state` garde l'ouverture de chaque section (clé = titre) ; `on_toggle` redessine le menu.
static func section(
	parent: Control, title: String, count: int, state: Dictionary, on_toggle: Callable, open_default: bool = true
) -> VBoxContainer:
	var open: bool = state.get(title, open_default)
	var b := Button.new()
	b.text = "%s  %s%s" % ["▾" if open else "▸", title, "  (%d)" % count if count >= 0 else ""]
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_size_override("font_size", 19)
	b.add_theme_color_override("font_color", UiStyle.GOLD)
	b.add_theme_stylebox_override("normal", UiStyle.box(Color(0.16, 0.12, 0.1, 0.95), UiStyle.GOLD_D, 1, 6))
	b.pressed.connect(
		func() -> void:
			state[title] = not open
			on_toggle.call()
	)
	parent.add_child(b)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.visible = open
	parent.add_child(box)
	return box


## En-tête de colonnes : [[texte, largeur], …].
static func header(parent: Control, cols: Array) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	parent.add_child(h)
	for c: Array in cols:
		var l := Label.new()
		l.text = str(c[0])
		l.custom_minimum_size = Vector2(float(c[1]), 0)
		l.add_theme_font_size_override("font_size", 15)
		l.add_theme_color_override("font_color", UiStyle.TXT_D)
		h.add_child(l)


## Ligne de tableau : chaque cellule est [texte ou Control, largeur]. Fond alterné selon `i`.
static func row(parent: Control, cells: Array, i: int = 0) -> HBoxContainer:
	var p := PanelContainer.new()
	var bg := Color(0.14, 0.11, 0.1, 0.9) if i % 2 == 0 else Color(0.1, 0.08, 0.07, 0.9)
	p.add_theme_stylebox_override("panel", UiStyle.box(bg, Color(0, 0, 0, 0), 0, 4))
	parent.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.custom_minimum_size = Vector2(0, ROW_H)
	p.add_child(h)
	for c: Array in cells:
		var w := float(c[1])
		if c[0] is Control:
			var ctl: Control = c[0]
			ctl.custom_minimum_size.x = maxf(ctl.custom_minimum_size.x, w)
			h.add_child(ctl)
		else:
			var l := Label.new()
			l.text = str(c[0])
			l.custom_minimum_size = Vector2(w, 0)
			l.clip_text = true
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.add_theme_font_size_override("font_size", 16)
			h.add_child(l)
	return h


## Petit bouton de ligne (Voir, ✕…).
static func button(text: String, cb: Callable, w: float = 90.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, 38)
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(cb)
	return b


## Menu déroulant : items = [[valeur, texte], …] ; `cb(valeur)` au choix.
static func dropdown(items: Array, current: Variant, cb: Callable, w: float = 220.0) -> OptionButton:
	var ob := OptionButton.new()
	ob.fit_to_longest_item = false  # largeur fixe : les menus restent dans l'écran
	ob.clip_text = true
	ob.custom_minimum_size = Vector2(w, 40)
	ob.add_theme_font_size_override("font_size", 16)
	for i in items.size():
		ob.add_item(str(items[i][1]), i)
		if items[i][0] == current:
			ob.select(i)
	ob.item_selected.connect(func(i: int) -> void: cb.call(items[i][0]))
	return ob


## Texte gris d'explication.
static func note(parent: Control, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(900, 0)
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", UiStyle.TXT_D)
	parent.add_child(l)
