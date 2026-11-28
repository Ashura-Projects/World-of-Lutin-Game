class_name SpeedMenu
extends Button
## Vitesse du jeu en menu déroulant (1.4.3) : fermé, il montre le choix actuel (« ▶ x1 ▾ », « ❚❚ Pause ▾ ») ;
## un toucher déroule Pause / x1 / x2 / x4 (data/time.json › speeds), un choix l'applique et referme.

var _list: VBoxContainer


func setup(parent: Control, pos: Vector2) -> void:
	position = pos
	custom_minimum_size = Vector2(118, 50)
	add_theme_font_size_override("font_size", 20)
	parent.add_child(self)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 3)
	_list.position = pos + Vector2(0, 54)
	_list.visible = false
	_list.z_index = 5
	parent.add_child(_list)
	for s: Variant in DataRegistry.get_table("time").get("speeds", [0, 1, 2, 4]):
		var b := Button.new()
		b.text = label(int(s))
		b.custom_minimum_size = Vector2(118, 52)
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(_pick.bind(int(s)))
		_list.add_child(b)
	pressed.connect(func() -> void: _list.visible = not _list.visible)
	EventBus.speed_changed.connect(func(_s: int) -> void: refresh())
	refresh()


static func label(s: int) -> String:
	return "❚❚ Pause" if s == 0 else "▶ x%d" % s


func _pick(s: int) -> void:
	GameClock.set_speed(s)
	_list.visible = false
	refresh()


func refresh() -> void:
	text = label(GameClock.speed) + " ▾"
	add_theme_stylebox_override("normal", UiStyle.box(UiStyle.BLOOD if GameClock.speed == 0 else UiStyle.IRON_L))
