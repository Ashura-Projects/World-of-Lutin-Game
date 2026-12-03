class_name HudWindows
extends Node
## Fenêtres en jeu : chaque fenêtre a une croix ✕ (ajoutée ici si elle n'en a pas), et reste dans la zone libre
## de l'écran (entre la barre du haut et celle du bas, sans couvrir les boutons de caméra).
## Sert aussi à « toucher la carte » pour choisir un endroit (unités, charrette…).

const AREA := Rect2(8, 66, 1516, 556)  # zone libre (barre du haut 62 px, barre du bas à 628, colonne caméra à droite)

var root: Control
var game: Node
var _items: Array = []  # [fenêtre, bouton ✕ ou null, était visible, fermeture]
var _pick_cb: Callable
var _pick_bar: PanelContainer
var _pick_label: Label


func setup(r: Control, g: Node) -> void:
	root = r
	game = g
	_pick_bar = PanelContainer.new()
	_pick_bar.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.BLOOD, UiStyle.GOLD, 2, 24))
	_pick_bar.position = Vector2(520, 72)
	_pick_bar.visible = false
	root.add_child(_pick_bar)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	_pick_bar.add_child(h)
	_pick_label = Label.new()
	_pick_label.add_theme_font_size_override("font_size", 22)
	h.add_child(_pick_label)
	h.add_child(UiStyle.close_button(cancel_pick))


## Inscrit une fenêtre. on_close = ce que fait la croix ; own_close = la fenêtre a déjà sa croix.
## companion : fenêtre ouverte par-dessus une autre (filtre d'une réserve, unité depuis Militaire) qui ne ferme pas
## celle d'en dessous. Les autres sont exclusives : en ouvrir une ferme celle qui était ouverte (1.6).
func add(panel: Control, on_close: Callable, own_close: bool = false, companion: bool = false) -> void:
	if companion:
		panel.set_meta("companion", true)
	var x: Button = null
	if not own_close:
		x = UiStyle.close_button(on_close)
		x.custom_minimum_size = Vector2(50, 46)
		x.visible = false
		root.add_child(x)
	_items.append([panel, x, false, on_close])


func _process(_d: float) -> void:
	for it: Array in _items:
		var p: Control = it[0]
		var x: Button = it[1]
		if not is_instance_valid(p):
			continue
		var shown := p.visible and p.is_visible_in_tree()
		if shown and not it[2] and not p.has_meta("companion"):
			_close_others(p)  # un seul menu ouvert à la fois
		if shown and not it[2] and p.get_parent() == root:
			root.move_child(p, -1)  # la fenêtre qui s'ouvre passe devant les autres (avec sa croix)
			if x != null:
				root.move_child(x, -1)
		it[2] = shown
		if shown:
			var mn := p.get_combined_minimum_size()
			if p.size.x > mn.x + 4.0 or p.size.y > mn.y + 4.0:
				p.reset_size()  # 1.6 : la fenêtre rétrécit avec son contenu (onglet plus petit)
			_clamp(p)
		if x != null:
			x.visible = shown
			if shown:
				x.position = p.position + Vector2(p.size.x - 40, -12)


## Ferme les autres fenêtres ouvertes (sauf les fenêtres « compagnes » ouvertes par-dessus).
func _close_others(keep: Control) -> void:
	for it: Array in _items:
		var p: Control = it[0]
		if p == keep or not is_instance_valid(p) or not p.is_visible_in_tree():
			continue
		it[2] = false
		var cb: Callable = it[3]
		if cb.is_valid():
			cb.call()
		if is_instance_valid(p) and p.visible:
			p.visible = false


## Garde la fenêtre dans la zone libre (aucun menu ne déborde sur la barre du bas).
func _clamp(p: Control) -> void:
	var pos := p.position
	pos.x = clampf(pos.x, AREA.position.x, maxf(AREA.position.x, AREA.end.x - p.size.x))
	pos.y = clampf(pos.y, AREA.position.y, maxf(AREA.position.y, AREA.end.y - p.size.y))
	if pos != p.position:
		p.position = pos


## Bouton « Retour » : ferme la fenêtre ouverte la plus au premier plan. Renvoie false s'il n'y en a pas.
func close_top() -> bool:
	var best: Array = []
	var best_i := -1
	for it: Array in _items:
		var p: Control = it[0]
		if is_instance_valid(p) and p.is_visible_in_tree() and p.get_parent() == root and p.get_index() > best_i:
			best_i = p.get_index()
			best = it
	if best.is_empty():
		return false
	var cb: Callable = best[3]
	if cb.is_valid():
		cb.call()
	else:
		best[0].visible = false
	return true


# --- toucher la carte pour choisir un endroit ----------------------------------------------------
func pick_cell(prompt: String, cb: Callable) -> void:
	_pick_cb = cb
	_pick_label.text = "  👆 %s" % prompt
	_pick_bar.visible = true
	root.move_child(_pick_bar, -1)


func picking() -> bool:
	return _pick_bar.visible


func cancel_pick() -> void:
	_pick_bar.visible = false
	_pick_cb = Callable()


## Appelé par la scène de jeu sur un toucher : renvoie true si le toucher a servi à choisir un endroit.
func on_tap(screen: Vector2) -> bool:
	if not picking():
		return false
	var cell := ground_cell(screen)
	if cell.y < 0:
		return true
	var cb := _pick_cb
	cancel_pick()
	if cb.is_valid():
		cb.call(cell)
	return true


## Case d'air au-dessus du bloc touché (là où un lutin peut se tenir).
func ground_cell(screen: Vector2) -> Vector3i:
	var cam: Camera3D = game.camera.cam
	var r := VoxelRaycast.cast(
		game.world, cam.project_ray_origin(screen), cam.project_ray_normal(screen), 400.0, WorldView.cut_y
	)
	if not r["hit"]:
		return Vector3i(-1, -1, -1)
	return r["pos"] + Vector3i.UP
