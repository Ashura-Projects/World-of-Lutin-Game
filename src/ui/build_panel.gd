class_name BuildPanel
extends PanelContainer
## Menu Construire : catégories en onglets en haut (Blocs, Sols et routes, Meubles, Décoration, Ateliers, Bâtiments),
## choix en dessous, puis les formes et outils. Choisir un élément réduit le menu en bulle (on voit l'écran) ;
## toucher la bulle le rouvre. « Déplacer » : 1 doigt bouge la caméra au lieu de construire.

signal collapsed(label: String)

var tool: BuildTool
var board: TaskBoard
var category: String = "blocks"
var block_group: String = "wood"  # famille de blocs montrée (1.6)
var clad_mode: bool = false  # Toiture : poser en revêtement plutôt qu'en bloc
var selection_label: String = ""
var _tabs: Dictionary = {}
var _choices: HFlowContainer
var _choice_buttons: Dictionary = {}  # bouton -> id (pour les verrous de technologie)
var _mode_buttons: Dictionary = {}
var _height_label: Label
var _move_btn: Button
var window_type: int = ShapeMesh.Shape.WINDOW_GLASS
var _shape_btn: OptionButton
var _rot_btn: Button
var _gate_row: HBoxContainer
var _gate_label: Label


func setup(t: BuildTool, b: TaskBoard) -> void:
	tool = t
	board = b
	add_theme_stylebox_override("panel", UiStyle.box(Color(0.08, 0.06, 0.06, 0.94), UiStyle.GOLD, 2, 8))
	custom_minimum_size = Vector2(1240, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	# 1) catégories
	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 6)
	tabs.add_theme_constant_override("v_separation", 4)
	v.add_child(tabs)
	for c: Array in BuildCatalog.CATEGORIES:
		var tb := Button.new()
		tb.text = c[1]
		tb.custom_minimum_size = Vector2(112, 42)  # 1.6 : 18 catégories sur deux rangées
		tb.add_theme_font_size_override("font_size", 13)
		tb.pressed.connect(show_category.bind(str(c[0])))
		tabs.add_child(tb)
		_tabs[c[0]] = tb
	var close := _small("▾", collapse)
	close.tooltip_text = "Réduire"
	tabs.add_child(close)
	# 2) choix de la catégorie
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1210, 190)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_choices = HFlowContainer.new()
	_choices.custom_minimum_size = Vector2(1190, 0)
	_choices.add_theme_constant_override("h_separation", 6)
	_choices.add_theme_constant_override("v_separation", 6)
	scroll.add_child(_choices)
	# 3) formes et outils
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	v.add_child(row)
	for m: Array in [
		[BuildTool.Mode.BLOCK, "Bloc"],
		[BuildTool.Mode.LINE, "Ligne"],
		[BuildTool.Mode.FILL, "Remplir"],
		[BuildTool.Mode.WALL, "Mur"],
		[BuildTool.Mode.ERASE, "Gomme"]
	]:
		var b2 := Button.new()
		b2.text = m[1]
		b2.custom_minimum_size = Vector2(118, 54)
		b2.add_theme_font_size_override("font_size", 19)
		b2.pressed.connect(_on_mode.bind(int(m[0])))
		row.add_child(b2)
		_mode_buttons[int(m[0])] = b2
	row.add_child(_small("−", func() -> void: _height(-1)))
	_height_label = Label.new()
	_height_label.custom_minimum_size = Vector2(80, 0)
	_height_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(_height_label)
	row.add_child(_small("+", func() -> void: _height(1)))
	var undo := Button.new()
	undo.text = "↶ Annuler"
	undo.custom_minimum_size = Vector2(150, 54)
	undo.tooltip_text = "Annule le dernier plan posé"
	undo.pressed.connect(_undo)
	row.add_child(undo)
	_move_btn = Button.new()
	_move_btn.text = "✋ Déplacer"
	_move_btn.toggle_mode = true
	_move_btn.custom_minimum_size = Vector2(170, 54)
	_move_btn.toggled.connect(_on_move_toggled)
	row.add_child(_move_btn)
	# 4) forme des blocs (escalier, demi-bloc, pente, arrondi…) et sens
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 6)
	v.add_child(srow)
	_shape_btn = shape_menu(Vector2(420, 50))  # forme : menu déroulant (1.6), plus de tours complets
	_shape_btn.item_selected.connect(func(i: int) -> void: _pick_shape(i))
	srow.add_child(_shape_btn)
	_rot_btn = Button.new()
	_rot_btn.custom_minimum_size = Vector2(170, 50)
	_rot_btn.add_theme_font_size_override("font_size", 18)
	_rot_btn.pressed.connect(func() -> void: _set_shape(tool.shape_code / 4, tool.shape_code % 4 + 1))
	srow.add_child(_rot_btn)
	_gate_row = HBoxContainer.new()
	srow.add_child(_gate_row)
	_gate_row.add_child(_small("L−", func() -> void: _gate(-1, 0)))
	_gate_row.add_child(_small("L+", func() -> void: _gate(1, 0)))
	_gate_label = Label.new()
	_gate_label.custom_minimum_size = Vector2(190, 0)
	_gate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gate_row.add_child(_gate_label)
	_gate_row.add_child(_small("P−", func() -> void: _gate(0, -1)))
	_gate_row.add_child(_small("P+", func() -> void: _gate(0, 1)))
	_set_shape(0, 0)
	_gate(0, 0)
	_height(0)
	show_category("blocks")
	_select_mode(BuildTool.Mode.BLOCK)


func _undo() -> void:
	if board != null:
		TaskCancel.undo_last_plans(board)
	else:
		tool.history.undo()


func _small(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(56, 52)
	b.pressed.connect(cb)
	return b


## Choix de la catégorie : remplit la zone des choix.
func show_category(cat: String) -> void:
	category = cat
	for k: String in _tabs:
		_tabs[k].add_theme_stylebox_override("normal", UiStyle.box(UiStyle.BLOOD if k == cat else UiStyle.IRON_L))
	for c in _choices.get_children():
		c.queue_free()
	_choice_buttons.clear()
	match cat:
		"blocks", "ground":
			if cat == "blocks":
				_block_groups()
			for b: Dictionary in DataRegistry.get_table("blocks").get("blocks", []):
				if (
					not b.has("cost")
					or b["id"] == "field_plot"
					or BuildCatalog.DEFENSE.has(b["id"])
					or BuildCatalog.STABLE.has(b["id"])
					or BuildCatalog.NAVAL.has(b["id"])
				):
					continue
				if (cat == "ground") != (BuildCatalog.GROUND.has(b["id"]) or b.get("surface", false)):
					continue
				if cat == "blocks" and str(b.get("group", "earth")) != block_group:
					continue  # 1.6 : blocs rangés par familles (bois, charpente, maçonnerie, toiture…)
				_add_block_choice(b)
		"windows":
			for wt: Array in [
				[ShapeMesh.Shape.WINDOW_OPEN, "Ouverture"],
				[ShapeMesh.Shape.WINDOW_GLASS, "Vitre"],
				[ShapeMesh.Shape.WINDOW_STAINED, "Vitrail"]
			]:
				var tb := Button.new()
				tb.text = "Type : %s" % wt[1]
				tb.custom_minimum_size = Vector2(230, 62)
				var wid: int = wt[0]
				tb.pressed.connect(_pick_window.bind(wid))
				if wid == window_type:
					tb.add_theme_stylebox_override("normal", UiStyle.box(UiStyle.BLOOD, UiStyle.GOLD))
				_choices.add_child(tb)
			for b: Dictionary in DataRegistry.get_table("blocks").get("blocks", []):
				if BuildCatalog.WINDOW_FRAMES.has(b["id"]):
					_add_block_choice(b)
		"rooms":
			RoomsMenu.fill(self, _choices)
		"defense", "stable", "naval":
			var list: Array = {
				"defense": BuildCatalog.DEFENSE, "stable": BuildCatalog.STABLE, "naval": BuildCatalog.NAVAL
			}[cat]
			for b: Dictionary in DataRegistry.get_table("blocks").get("blocks", []):
				if list.has(b["id"]):
					_add_block_choice(b)
			for b: Dictionary in DataRegistry.get_table("buildings").get("buildings", []):
				if list.has(b["id"]):
					add_object_choice(b)
		_:
			for b: Dictionary in DataRegistry.get_table("buildings").get("buildings", []):
				if b.get("zone", false) or BuildCatalog.category_of(b) != cat:
					continue
				add_object_choice(b)
	_refresh_locks()


## Familles de blocs (1.6) : une rangée de boutons au-dessus des blocs, la famille choisie en rouge.
func _block_groups() -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(1180, 0)
	row.add_theme_constant_override("separation", 6)
	_choices.add_child(row)
	for g: Array in BuildCatalog.BLOCK_GROUPS:
		var b := Button.new()
		b.text = g[1]
		b.custom_minimum_size = Vector2(186, 44)
		b.add_theme_font_size_override("font_size", 16)
		var id: String = g[0]
		b.add_theme_stylebox_override("normal", UiStyle.box(UiStyle.BLOOD if id == block_group else UiStyle.IRON_L))
		b.pressed.connect(_set_group.bind(id))
		row.add_child(b)
	if block_group == "roof":  # 1.6 : revêtement de toit (couche sur la face du dessus)
		var c := Button.new()
		c.text = "Revêtement : %s" % ("OUI" if clad_mode else "non")
		c.tooltip_text = "Poser une couche (tuiles, ardoises…) sur le dessus d'un toit déjà construit"
		c.custom_minimum_size = Vector2(0, 44)
		c.add_theme_font_size_override("font_size", 16)
		if clad_mode:
			c.add_theme_stylebox_override("normal", UiStyle.box(UiStyle.BLOOD, UiStyle.GOLD))
		c.pressed.connect(
			func() -> void:
				clad_mode = not clad_mode
				show_category("blocks")
		)
		row.add_child(c)


func _set_group(id: String) -> void:
	block_group = id
	show_category("blocks")


func _add_block_choice(b: Dictionary) -> void:
	var n := int(b["num"])
	var btn := Button.new()
	btn.text = b["name"]
	btn.custom_minimum_size = Vector2(190, 62)
	btn.add_theme_font_size_override("font_size", 17)
	var at := AtlasTexture.new()
	at.atlas = load(WorldView.ATLAS_PATH)
	var cols := tool.world.types.atlas_cols
	var tile := tool.world.types.tile_top[n] if b.get("surface", false) else tool.world.types.tile_side[n]
	var px := int(DataRegistry.get_table("atlas").get("tile", 32))
	at.region = Rect2((tile % cols) * px, (tile / cols) * px, px, px)
	btn.icon = at
	btn.expand_icon = false
	btn.add_theme_constant_override("icon_max_width", 40)
	btn.pressed.connect(_choose_block.bind(n, str(b["name"]), bool(b.get("surface", false))))
	_choices.add_child(btn)
	_choice_buttons[btn] = b["id"]


func add_object_choice(b: Dictionary, parent: Container = null) -> void:
	if b.get("hidden", false):
		return  # anciens bâtiments entiers (chapelle, église, caserne, cimetière) : remplacés par des pièces
	var btn := Button.new()
	var cost := []
	for k: String in b.get("cost", {}):
		cost.append("%d %s" % [int(b["cost"][k]), str(Stockpile._resource(k).get("name", k)).to_lower()])
	btn.text = "%s\n%s" % [b["name"], ", ".join(cost)]
	btn.custom_minimum_size = Vector2(230, 66)
	btn.add_theme_font_size_override("font_size", 15)
	btn.pressed.connect(_choose_object.bind(str(b["id"]), str(b["name"])))
	(parent if parent != null else _choices).add_child(btn)
	_choice_buttons[btn] = b["id"]


## Type de fenêtre choisi : posable tout de suite, cadre dans le dernier matériau de cadre (planches sinon).
func _pick_window(wid: int) -> void:
	window_type = wid
	var mat := tool.material_id
	var ok := false
	for id: String in BuildCatalog.WINDOW_FRAMES:
		ok = ok or tool.world.types.num(id) == mat
	if not ok:
		mat = tool.world.types.num("plank_block")
	category = "windows"
	_choose_block(mat, str(DataRegistry.block(mat).get("name", "")), false)


## Raccourci des pièces religieuses : Fenêtres › Vitrail.
func open_stained_glass() -> void:
	window_type = ShapeMesh.Shape.WINDOW_STAINED
	show_category("windows")


func _choose_block(n: int, label: String, surface: bool) -> void:
	tool.clad = clad_mode and category == "blocks" and block_group == "roof"
	tool.material_id = n
	if category == "windows":
		# fenêtre : le cadre dans ce matériau ; « Ligne » / « Remplir » sur un mur = fenêtre de la taille voulue
		var rot := posmod(roundi(-tool.camera.yaw / (PI / 2.0)), 2)
		_set_shape(window_type, rot)
		label = "%s (%s)" % [ShapeMesh.NAMES[window_type], label]
	elif tool.shape_code / 4 >= ShapeMesh.BUILD_SHAPES:
		_set_shape(0, 0)
	if surface:
		_select_mode(BuildTool.Mode.ROAD)
	elif tool.mode in [BuildTool.Mode.ROAD, BuildTool.Mode.OBJECT, BuildTool.Mode.ERASE]:
		_select_mode(BuildTool.Mode.BLOCK)
	if tool.clad:
		label = "Revêtement : %s" % label
	_selected(label)


func _choose_object(kind: String, label: String) -> void:
	tool.clad = false
	tool.object_kind = kind
	_gate(0, 0)
	_select_mode(BuildTool.Mode.OBJECT)
	_selected(label)


## Un élément choisi : le menu se réduit en bulle pour libérer l'écran.
func _selected(label: String) -> void:
	selection_label = label
	collapse()


func collapse() -> void:
	visible = false
	collapsed.emit(selection_label if selection_label != "" else "Construire")


func _select_mode(m: int) -> void:
	tool.mode = m as BuildTool.Mode
	for k: int in _mode_buttons:
		_mode_buttons[k].add_theme_stylebox_override("normal", UiStyle.box(UiStyle.BLOOD if k == m else UiStyle.IRON_L))
	if m == BuildTool.Mode.ERASE:
		selection_label = "Gomme"


## Menu déroulant de toutes les formes (cube, demi-blocs, escalier, pentes, arrondis, fenêtres).
static func shape_menu(sz: Vector2) -> OptionButton:
	var ob := OptionButton.new()
	ob.fit_to_longest_item = false
	ob.custom_minimum_size = sz
	ob.add_theme_font_size_override("font_size", 18)
	for i in ShapeMesh.NAMES.size():
		ob.add_item("Forme : %s" % ShapeMesh.NAMES[i], i)
	return ob


## Forme choisie dans le menu : une fenêtre se pose dans le mur, face à la caméra.
func _pick_shape(i: int) -> void:
	if i >= ShapeMesh.Shape.WINDOW_OPEN:
		window_type = i
		_set_shape(i, posmod(roundi(-tool.camera.yaw / (PI / 2.0)), 2))
	else:
		_set_shape(i, tool.shape_code % 4)


## Forme des blocs posés (ShapeMesh) ; « Sens » tourne d'un quart de tour.
func _set_shape(shape: int, rot: int) -> void:
	shape = shape % ShapeMesh.NAMES.size()  # toutes les formes, fenêtres comprises (ouverte, vitrée, vitrail)
	rot = rot % 4
	tool.shape_code = shape * 4 + rot if shape > 0 else 0
	_shape_btn.select(shape)
	_rot_btn.text = "⟳ Sens %d" % (rot + 1)
	_rot_btn.disabled = shape in [0, 1, 2]


## Bouton de mode : la Gomme réduit aussi le menu en bulle (on voit ce qu'on gomme).
func _on_mode(m: int) -> void:
	_select_mode(m)
	if m == BuildTool.Mode.ERASE:
		_selected("Gomme")


## Pont-levis : largeur et longueur (1 à 4), lues quand on le pose.
func _gate(dw: int, dl: int) -> void:
	tool.gate_size = Vector2i(clampi(tool.gate_size.x + dw, 1, 4), clampi(tool.gate_size.y + dl, 1, 4))
	_gate_label.text = "Pont-levis %d × %d" % [tool.gate_size.x, tool.gate_size.y]
	_gate_row.visible = tool.object_kind == "drawbridge"


func _height(d: int) -> void:
	tool.wall_height = clampi(tool.wall_height + d, 1, 16)
	_height_label.text = "Mur %d" % tool.wall_height


func _on_move_toggled(on: bool) -> void:
	tool.move_only = on
	tool.camera.pan_enabled = on or not tool.active


func _process(_d: float) -> void:
	if visible and Engine.get_process_frames() % 30 == 0:
		_refresh_locks()


func _refresh_locks() -> void:
	for b: Button in _choice_buttons:
		var locked := Research.is_locked(_choice_buttons[b])
		b.disabled = locked
		b.tooltip_text = "Technologie requise" if locked else ""
