class_name GroupSelect
extends Control
## Sélection de plusieurs lutins (1.6). Le raccourci ⬚ (colonne de droite) active le mode : on pose le doigt et on
## glisse, un cadre se dessine ; à la levée, les lutins du village dans le cadre sont choisis (anneaux bleus).
## Une barre de groupe apparaît : toucher le sol = tous y vont (en carré, sans se chevaucher), Base, Explorer,
## Former une unité, Libérer. La croix ✕ ou le bouton Retour quittent la sélection.

var game: Node
var hud: Hud
var on: bool = false  # mode « cadre » actif (le doigt dessine au lieu de déplacer la caméra)
var ids: Array = []  # lutins choisis
var _start := Vector2(-1, -1)
var _end := Vector2.ZERO
var _bar: PanelContainer
var _title: Label
var toggle: Button  # raccourci ⬚ (colonne de droite, HudTools)


func setup(h: Hud, g: Node) -> void:
	hud = h
	game = g
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar = PanelContainer.new()
	_bar.add_theme_stylebox_override("panel", UiStyle.box(Color(0.08, 0.06, 0.06, 0.92), UiStyle.GOLD, 2, 12))
	_bar.position = Vector2(560, 66)
	_bar.visible = false
	h.root.add_child(_bar)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_bar.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	v.add_child(head)
	_title = UiStyle.title_label("", 22)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.custom_minimum_size = Vector2(380, 0)
	head.add_child(_title)
	head.add_child(UiStyle.close_button(clear))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	v.add_child(row)
	for e: Array in [["Base", _home], ["Explorer", _explore], ["Former une unité", _make_unit], ["Libérer", clear]]:
		var b := Button.new()
		b.text = e[0]
		b.custom_minimum_size = Vector2(0, 50)
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(e[1])
		row.add_child(b)
	var hint := Label.new()
	hint.text = "Touchez le sol : tout le groupe y va."
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", UiStyle.TXT_D)
	v.add_child(hint)


func set_mode(active: bool) -> void:
	on = active
	mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	if toggle != null:
		toggle.set_pressed_no_signal(on)
	_start = Vector2(-1, -1)
	queue_redraw()


func active() -> bool:
	return not ids.is_empty()


func _gui_input(event: InputEvent) -> void:
	if not on:
		return
	var pressed := false
	var released := false
	var pos := Vector2.ZERO
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		pos = event.position
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventScreenDrag or event is InputEventMouseMotion:
		if _start.x >= 0.0:
			_end = event.position
			queue_redraw()
		accept_event()
		return
	else:
		return
	accept_event()
	if pressed:
		_start = pos
		_end = pos
	elif released and _start.x >= 0.0:
		_end = pos
		pick(Rect2(_start, Vector2.ZERO).expand(_end))
		_start = Vector2(-1, -1)
		set_mode(false)
	queue_redraw()


func _draw() -> void:
	if on and _start.x >= 0.0:
		var r := Rect2(_start, Vector2.ZERO).expand(_end)
		draw_rect(r, Color(0.35, 0.6, 1.0, 0.18))
		draw_rect(r, Color(0.55, 0.75, 1.0, 0.9), false, 3.0)
	elif on:
		draw_string(ThemeDB.fallback_font, Vector2(560, 110), "Glissez le doigt pour entourer des lutins", 0, -1, 26)


## Choisit les lutins du village (vivants, montrés, pas en cage) dont l'écran tombe dans le cadre.
func pick(r: Rect2) -> void:
	ids.clear()
	var cam: Camera3D = game.camera.cam
	for l: Lutin in game.colony.lutins:
		var p := l.pos + Vector3(0, 0.5, 0)
		if cam.is_position_behind(p) or not WorldView.shown(l.pos.y) or l.jailed.y >= 0:
			continue
		if r.grow(12.0).has_point(cam.unproject_position(p)):
			ids.append(l.id)
	_refresh()
	if not ids.is_empty():
		hud.show_lutin(null)


func clear() -> void:
	ids.clear()
	_refresh()


func _refresh() -> void:
	game.lutins_view.group_ids.clear()
	for id: int in ids:
		game.lutins_view.group_ids[id] = true
	_bar.visible = not ids.is_empty()
	_title.text = "%d lutin(s) choisi(s)" % ids.size()


func _members() -> Array:
	var out := []
	for id: int in ids:
		var l: Lutin = game.colony.find_lutin(id)
		if l != null:
			out.append(l)
	return out


## Toucher le sol : chacun va sur sa case d'un carré centré sur l'endroit touché.
func on_tap(screen: Vector2) -> bool:
	if ids.is_empty():
		return false
	var cam: Camera3D = game.camera.cam
	var r := VoxelRaycast.cast(
		game.world, cam.project_ray_origin(screen), cam.project_ray_normal(screen), 400.0, WorldView.cut_y
	)
	if not r["hit"]:
		return true
	var c: Vector3i = r["pos"] + Vector3i.UP
	var ms := _members()
	var side := ceili(sqrt(float(ms.size())))
	for i in ms.size():
		var off := Vector3i(i % side - side / 2, 0, i / side - side / 2)
		var dest := Pathfinder.snap(game.world, c + off, 4)
		LutinOrders.give(game.colony, game.board, ms[i], "move", dest if dest.y >= 0 else c)
	EventBus.alert.emit("ordre", "Le groupe (%d) se met en route." % ms.size())
	return true


func _home() -> void:
	for l: Lutin in _members():
		LutinOrders.give(game.colony, game.board, l, "move", game.colony.stock.pos)


func _explore() -> void:
	for l: Lutin in _members():
		LutinOrders.give(game.colony, game.board, l, "explore", l.cell)


## Le premier choisi devient capitaine d'une nouvelle unité (Armée) avec les autres.
func _make_unit() -> void:
	var ms := _members()
	if ms.is_empty():
		return
	var uid: int = game.sim.units.create("Groupe de %s" % ms[0].name, ms[0].id, ids.slice(1))
	EventBus.alert.emit(
		"info", "Unité formée (%d lutins)." % ms.size() if uid >= 0 else "Impossible de former l'unité."
	)
	clear()
