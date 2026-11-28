class_name ShipDesigner
extends PanelContainer
## Concevoir un navire (1.5) : une petite visionneuse montre le navire en entier, en coupe de côté ou couche par
## couche ; on choisit un modèle (frégate, galion, vaisseau de ligne, navire marchand…) puis chaque élément :
## longueur, hauteur d'armature, mâts, voiles carrées ou triangulaires, canons, trappes, pièces de la cale,
## hamacs, coffres, beaupré, filets, nid-de-pie. Le coût s'affiche ; « Construire » lance le chantier.
## Débug (construction libre) : le navire apparaît fini à quai.

const STEPPERS := [
	["length", "Longueur (blocs)"],
	["height", "Hauteur d'armature"],
	["masts", "Mâts"],
	["cannons", "Canons"],
	["hatches", "Trappes en grille de fer"],
	["rooms", "Pièces de la cale"],
	["hammocks", "Hamacs (matelots)"],
	["chests", "Coffres de cale"]
]

var game: Node
var yard_id: int = -1
var design: Dictionary = {}
var view_mode: String = "full"
var layer: int = 1
var _yaw: float = 0.6
var _body: VBoxContainer
var _vp: SubViewport
var _ship_root: Node3D
var _cam: Camera3D
var _modes: HBoxContainer
var _info: Label


func setup(g: Node) -> void:
	game = g
	add_theme_stylebox_override("panel", UiStyle.box(UiStyle.IRON, UiStyle.GOLD, 3, 10))
	custom_minimum_size = Vector2(1180, 0)
	var v := VBoxContainer.new()
	add_child(v)
	var t := UiStyle.title_label("Concevoir un navire", 26)
	v.add_child(t)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	var left := VBoxContainer.new()
	h.add_child(left)
	var vc := SubViewportContainer.new()
	vc.custom_minimum_size = Vector2(560, 360)
	vc.stretch = true
	left.add_child(vc)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.size = Vector2i(560, 360)
	vc.add_child(_vp)
	_build_stage()
	_modes = HBoxContainer.new()
	_modes.add_theme_constant_override("separation", 4)
	left.add_child(_modes)
	_info = Label.new()
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(560, 0)
	_info.add_theme_font_size_override("font_size", 16)
	left.add_child(_info)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(580, 500)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(scroll)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 5)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_body)
	visible = false


## Petite scène de la visionneuse : eau, ciel, lumière, caméra.
func _build_stage() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("9cc4e4")
	env.environment.ambient_light_color = Color(0.75, 0.75, 0.8)
	env.environment.ambient_light_energy = 0.9
	_vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.7, 0)
	_vp.add_child(sun)
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(120, 120)
	sea.mesh = pm
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.2, 0.42, 0.6, 0.55)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sea.material_override = wm
	_vp.add_child(sea)
	_ship_root = Node3D.new()
	_vp.add_child(_ship_root)
	_cam = Camera3D.new()
	_cam.fov = 45
	_vp.add_child(_cam)


func open(yard: int) -> void:
	yard_id = yard
	if design.is_empty():
		design = ShipDesign.from_preset("frigate")
	visible = true
	refresh()


func refresh() -> void:
	ShipDesign.clamp_all(design)
	layer = clampi(layer, 1, int(design["height"]))
	_render()
	_fill_modes()
	for c in _body.get_children():
		c.queue_free()
	_label("Modèle", 19, UiStyle.GOLD)
	var grid := GridContainer.new()
	grid.columns = 3
	_body.add_child(grid)
	for p: Dictionary in ShipDesign.presets():
		var b := Button.new()
		b.text = "%s\n%s" % [str(p["name"]).replace(" (Man'O'War)", ""), "guerre" if p["role"] == "war" else "commerce"]
		b.custom_minimum_size = Vector2(186, 58)
		b.add_theme_font_size_override("font_size", 13)
		var pid: String = p["id"]
		b.pressed.connect(func() -> void: _set_design(ShipDesign.from_preset(pid)))
		if design.get("preset", "") == pid:
			b.add_theme_stylebox_override("normal", UiStyle.box(UiStyle.BLOOD, UiStyle.GOLD, 2, 6))
		grid.add_child(b)
	var role := _row("Rôle :")
	_toggle(role, "Guerre", design["role"] == "war", func() -> void: _set_val("role", "war"))
	_toggle(role, "Commerce", design["role"] == "trade", func() -> void: _set_val("role", "trade"))
	_label("Éléments", 19, UiStyle.GOLD)
	for s: Array in STEPPERS:
		var k: String = s[0]
		var r := _row("%s :" % s[1])
		_btn(r, "−", func() -> void: _step(k, -2 if k == "cannons" else -1), 54)
		var l := Label.new()
		l.text = "  %d  (max %d)  " % [int(design[k]), ShipDesign.max_of(design, k)]
		l.add_theme_font_size_override("font_size", 17)
		r.add_child(l)
		_btn(r, "+", func() -> void: _step(k, 2 if k == "cannons" else 1), 54)
	var sr := _row("Voiles :")
	_toggle(sr, "Carrées", design["sails"] == "square", func() -> void: _set_val("sails", "square"))
	_toggle(sr, "Triangulaires", design["sails"] == "triangle", func() -> void: _set_val("sails", "triangle"))
	var tr := _row("Gréement :")
	for o: Array in [["bowsprit", "Proue / beaupré"], ["nets", "Filets"], ["crows_nest", "Nid-de-pie"]]:
		var key: String = o[0]
		_toggle(tr, str(o[1]), bool(design[key]), func() -> void: _set_val(key, not bool(design[key])))
	_label("Fournitures (posées automatiquement)", 19, UiStyle.GOLD)
	var parts := PackedStringArray()
	for p: Array in ShipDesign.parts(design):
		if int(p[2]) > 0:
			parts.append("%s : %d" % [p[1], int(p[2])])
	_label(" · ".join(parts), 15)
	_cost_block()
	_validate_block()


func _set_design(d: Dictionary) -> void:
	design = d
	refresh()


func _set_val(k: String, v: Variant) -> void:
	design[k] = v
	design["preset"] = "custom"
	refresh()


func _step(k: String, by: int) -> void:
	design[k] = int(design[k]) + by
	design["preset"] = "custom"
	refresh()


func _cost_block() -> void:
	var st: Stockpile = game.colony.stock
	var c := ShipDesign.cost(design)
	_label("Coût", 19, UiStyle.GOLD)
	var parts := PackedStringArray()
	var ok := true
	for k: String in c:
		var have := st.count(k)
		parts.append("%s %d/%d" % [str(Stockpile._resource(k).get("name", k)), have, int(c[k])])
		ok = ok and have >= int(c[k])
	_label(", ".join(parts), 16, UiStyle.TXT if ok else Color("e8a070"))
	_label(
		(
			"Travail : %d s de charpentier de marine · Coque : %d PV · Cale : %d objets"
			% [int(ShipDesign.work(design)), int(ShipDesign.max_hp(design)), ShipDesign.cargo_capacity(design)]
		),
		15,
		UiStyle.TXT_D
	)


func _validate_block() -> void:
	var bad := ShipDesign.problems(design)
	for p: String in bad:
		_label("⚠ " + p, 17, Color("ff8a7a"))
	var r := _row("")
	var name_edit := LineEdit.new()
	name_edit.text = str(design.get("name", "Navire"))
	name_edit.custom_minimum_size = Vector2(240, 48)
	name_edit.text_changed.connect(func(t: String) -> void: design["name"] = t)
	r.add_child(name_edit)
	var instant: bool = game.sim.rules.free_build or game.sim.rules.free_ships
	var go := _btn(r, "Débug : fini à quai" if instant else "Construire au chantier", _launch.bind(instant), 280)
	UiStyle.make_primary(go)
	go.disabled = not bad.is_empty() or yard_id < 0
	if yard_id < 0:
		_label("Touchez un chantier naval construit pour lancer la construction.", 15, UiStyle.TXT_D)


func _launch(instant: bool) -> void:
	var res: Variant = game.sim.ships.start_build(yard_id, design, instant)
	if res is String:
		EventBus.alert.emit("alerte", res)
		return
	visible = false


# --- Visionneuse ---


func _render() -> void:
	for c in _ship_root.get_children():
		c.queue_free()
	var m := ShipModel.build(design, {"mode": view_mode, "layer": layer})
	m.position.y = 0.0
	m.rotation.y = _yaw if view_mode == "full" else 0.0
	_ship_root.add_child(m)
	var length := float(design["length"])
	var dist := 6.0 + length * 1.05
	match view_mode:
		"cut":
			_cam.look_at_from_position(Vector3(-dist, 1.5 + length * 0.1, 0.0), Vector3(0, 0.5, 0))
		"layer":
			_cam.look_at_from_position(
				Vector3(-dist * 0.35, dist * 0.95, 0.5), Vector3(0, ShipModel.level_y(design, layer), 0)
			)
		_:
			_cam.look_at_from_position(
				Vector3(-dist * 0.8, dist * 0.45, dist * 0.55), Vector3(0, 2.0 + length * 0.08, 0)
			)
	var role := "guerre" if design["role"] == "war" else "commerce"
	_info.text = (
		"%s — %s · %d × %d blocs · équipage : %d au moins, %d hamacs + le capitaine"
		% [
			ShipDesign.class_name_of(design),
			role,
			int(design["length"]),
			ShipDesign.width(design),
			ShipDesign.min_crew(design),
			int(design["hammocks"])
		]
	)


func _fill_modes() -> void:
	for c in _modes.get_children():
		c.queue_free()
	for m: Array in [["full", "Entier"], ["cut", "Coupe de côté"], ["layer", "Par couche"]]:
		var mid: String = m[0]
		var b := Button.new()
		b.text = m[1]
		b.custom_minimum_size = Vector2(150, 48)
		b.pressed.connect(
			func() -> void:
				view_mode = mid
				refresh()
		)
		if view_mode == mid:
			b.add_theme_stylebox_override("normal", UiStyle.box(UiStyle.BLOOD, UiStyle.GOLD, 2, 6))
		_modes.add_child(b)
	if view_mode == "layer":
		for d: int in [-1, 1]:
			var b := Button.new()
			b.text = "▼" if d < 0 else "▲"
			b.custom_minimum_size = Vector2(46, 48)
			b.pressed.connect(
				func() -> void:
					layer += d
					refresh()
			)
			_modes.add_child(b)
		var l := Label.new()
		l.text = " couche %d/%d" % [layer, int(design["height"])]
		_modes.add_child(l)
	elif view_mode == "full":
		for d: float in [-0.5, 0.5]:
			var b := Button.new()
			b.text = "⟲" if d < 0 else "⟳"
			b.custom_minimum_size = Vector2(46, 48)
			b.pressed.connect(
				func() -> void:
					_yaw += d
					_render()
			)
			_modes.add_child(b)


# --- Petits outils d'interface ---


func _label(t: String, size: int = 17, c: Color = UiStyle.TXT) -> void:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(560, 0)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	_body.add_child(l)


func _row(title: String) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 4)
	_body.add_child(r)
	if title != "":
		var l := Label.new()
		l.text = title
		l.custom_minimum_size = Vector2(200, 0)
		l.add_theme_font_size_override("font_size", 16)
		r.add_child(l)
	return r


func _btn(row: HBoxContainer, t: String, cb: Callable, w: int) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(w, 46)
	b.add_theme_font_size_override("font_size", 16)
	b.pressed.connect(cb)
	row.add_child(b)
	return b


func _toggle(row: HBoxContainer, t: String, on: bool, cb: Callable) -> void:
	var b := _btn(row, t, cb, 150)
	if on:
		b.add_theme_stylebox_override("normal", UiStyle.box(UiStyle.BLOOD, UiStyle.GOLD, 2, 6))
