class_name ResourcesPanel
extends PanelContainer
## Menu Ressources : tout ce qui est en réserve, rangé par catégories (onglets), avec la variation de la veille.

const CATEGORIES := [
	["all", "Tout"],
	["food", "Nourriture"],
	["drink", "Boissons"],
	["raw", "Matières"],
	["processed", "Transformé"],
	["tool", "Outils"],
	["weapon", "Armes"],
	["furniture", "Meubles"],
	["medicine", "Remèdes"],
	["currency", "Monnaie"]
]

var game: Node
var category: String = "all"
var _pick: OptionButton
var _grid: GridContainer
var _total: Label


func setup(g: Node) -> void:
	game = g
	add_theme_stylebox_override("panel", UiStyle.box(UiStyle.IRON, UiStyle.GOLD, 3, 10))
	custom_minimum_size = Vector2(1000, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	var head := HBoxContainer.new()  # titre + catégorie en menu déroulant (compact)
	head.add_theme_constant_override("separation", 16)
	v.add_child(head)
	head.add_child(UiStyle.title_label("Ressources", 30))
	_pick = OptionButton.new()
	_pick.custom_minimum_size = Vector2(260, 50)
	_pick.add_theme_font_size_override("font_size", 20)
	for c: Array in CATEGORIES:
		_pick.add_item(str(c[1]))
	_pick.item_selected.connect(func(i: int) -> void: open(str(CATEGORIES[i][0])))
	head.add_child(_pick)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(980, 380)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 24)
	_grid.add_theme_constant_override("v_separation", 4)
	scroll.add_child(_grid)
	_total = Label.new()
	_total.add_theme_color_override("font_color", UiStyle.TXT_D)
	v.add_child(_total)


func open(cat: String = "") -> void:
	if cat != "":
		category = cat
	for i in CATEGORIES.size():
		if CATEGORIES[i][0] == category:
			_pick.select(i)
	refresh()


func refresh() -> void:
	for c in _grid.get_children():
		c.queue_free()
	var st: Stockpile = game.colony.stock
	var delta: Dictionary = game.sim.village.daily_delta
	var ids: Array = st.items.keys()
	ids.sort_custom(
		func(a: String, b: String) -> bool:
			return str(Stockpile._resource(a).get("name", a)) < str(Stockpile._resource(b).get("name", b))
	)
	var n := 0
	for id: String in ids:
		var r := Stockpile._resource(id)
		if st.count(id) <= 0 or (category != "all" and str(r.get("category", "")) != category):
			continue
		var row := HBoxContainer.new()  # dessin de la ressource + son nom + quantité
		row.custom_minimum_size = Vector2(310, 38)
		row.add_theme_constant_override("separation", 8)
		row.add_child(ResIcon.make(id, 34))
		var l := Label.new()
		var d := int(delta.get(id, 0))
		l.text = "%s : %d%s" % [r.get("name", id), st.count(id), "  (%+d)" % d if d != 0 else ""]
		l.add_theme_font_size_override("font_size", 19)
		row.add_child(l)
		_grid.add_child(row)
		n += 1
	_total.text = (
		"%d sorte(s) d'objets · nourriture totale : %d" % [n, st.food_total()] if n > 0 else "Rien en réserve ici."
	)


func _process(_d: float) -> void:
	if visible and Engine.get_process_frames() % 30 == 0:
		refresh()
