class_name SettlementsPanel
extends PanelContainer
## Villages et villes (1.4, réorganisé en 1.6). En haut : le village choisi (menu déroulant) et quatre onglets.
## Village : nom, règles de ville (✓ / ✗), foyers, soldats et unités, bâtiments par catégorie — en sections
## repliables et en tableaux. Pièces : chaque pièce sur sa ligne (type, taille, lits, occupants), dépliable pour
## le détail (objets, ce qui manque, bonus, ce qu'elle pourrait devenir). Habitants : filtres en menus déroulants
## et tableau (métier modifiable). Ateliers : qui y travaille, ce qui est commandé.

const TABS := [["village", "Village"], ["rooms", "Pièces"], ["people", "Habitants"], ["shops", "Ateliers"]]

var game: Node
var tab: String = "village"
var selected: int = -1
var open: Dictionary = {}  # sections repliées / dépliées (titre -> bool)
var f_place: int = -1
var f_job: String = ""
var f_age: String = ""
var f_soldiers: bool = false
var f_room: String = ""
var _body: VBoxContainer
var _tabs: Dictionary = {}
var _pick: HBoxContainer


func setup(g: Node) -> void:
	game = g
	add_theme_stylebox_override("panel", UiStyle.box(UiStyle.IRON, UiStyle.GOLD, 3, 10))
	custom_minimum_size = Vector2(1100, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	v.add_child(head)
	var t := UiStyle.title_label("Villages", 28)
	t.custom_minimum_size = Vector2(150, 0)
	head.add_child(t)
	_pick = HBoxContainer.new()
	head.add_child(_pick)
	for e: Array in TABS:
		var b := Button.new()
		b.text = e[1]
		b.custom_minimum_size = Vector2(150, 48)
		b.pressed.connect(show_tab.bind(str(e[0])))
		head.add_child(b)
		_tabs[e[0]] = b
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1080, 450)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 4)
	scroll.add_child(_body)


func refresh() -> void:
	show_tab(tab)


func open_people() -> void:
	visible = not visible or tab != "people"
	if visible:
		show_tab("people")


func show_tab(t: String) -> void:
	tab = "village" if t == "villages" else t
	for k: String in _tabs:
		_tabs[k].add_theme_stylebox_override("normal", UiStyle.box(UiStyle.BLOOD if k == tab else UiStyle.IRON_L))
	for c in _body.get_children():
		_body.remove_child(c)  # retiré tout de suite : la fenêtre reprend la taille du nouvel onglet
		c.queue_free()
	_village_picker()
	var e := current()
	match tab:
		"village":
			if not e.is_empty():
				_village(e)
		"rooms":
			SettlementRooms.fill(self, _body, e)
		"people":
			SettlementPeople.fill(self, _body)
		"shops":
			if not e.is_empty():
				_shops(e)
	reset_size.call_deferred()  # la fenêtre reprend la taille du nouvel onglet


func st() -> Settlements:
	return game.sim.settlements


## Village choisi (le premier par défaut).
func current() -> Dictionary:
	var e: Dictionary = st().find(selected)
	if e.is_empty() and not st().items.is_empty():
		e = st().items[0]
		selected = e["id"]
	return e


func _village_picker() -> void:
	for c in _pick.get_children():
		c.queue_free()
	var items := []
	for e: Dictionary in st().items:
		items.append(
			[
				e["id"],
				"%s %s (%d)" % ["Ville" if e["kind"] == "city" else "Village", e["name"], st().residents(e).size()]
			]
		)
	if items.is_empty():
		return
	_pick.add_child(UiTable.dropdown(items, selected, func(id: Variant) -> void: _select(int(id)), 300))


func _select(id: int) -> void:
	selected = id
	refresh()


# --- onglet Village --------------------------------------------------------------------------------
func _village(e: Dictionary) -> void:
	var col: Colony = game.colony
	var r0 := HBoxContainer.new()
	r0.add_theme_constant_override("separation", 8)
	_body.add_child(r0)
	var name := LineEdit.new()
	name.text = e["name"]
	name.custom_minimum_size = Vector2(380, 44)
	name.text_submitted.connect(func(t: String) -> void: e["name"] = t)
	r0.add_child(name)
	r0.add_child(UiTable.button("Voir", func() -> void: game.camera.focus(Vector3(e["cell"])), 110))
	UiTable.note(_body, "Fondez un autre village avec une « Balise de village » (Construire › Défense).")
	var check: Array = st().city_check(e)
	var rules := UiTable.section(_body, "Devenir une ville", check[1].size(), open, refresh, e["kind"] != "city")
	for i in check[1].size():
		UiTable.row(rules, [[str(check[1][i]), 1000]], i)
	var homes: Array = st().households(e)
	var hs := UiTable.section(_body, "Foyers", homes.size(), open, refresh)
	UiTable.header(hs, [["Membres", 520], ["Logement", 460]])
	for i in homes.size():
		var h: Array = homes[i]
		UiTable.row(hs, [[", ".join(h.map(func(l: Lutin) -> String: return l.name)), 520], [home_text(h[0]), 460]], i)
	var soldiers := st().residents(e).filter(func(l: Lutin) -> bool: return l.job == "soldier" or l.unit_id >= 0)
	var us := []
	for u: Dictionary in game.sim.units.units.values():
		var cap := col.find_lutin(int(u["captain"]))
		if cap != null and int(st().of_lutin(cap).get("id", -1)) == int(e["id"]):
			us.append(u)
	var ss := UiTable.section(_body, "Armée (soldats et unités)", soldiers.size(), open, refresh, false)
	UiTable.header(ss, [["Unité", 360], ["Type", 260], ["Soldats", 120]])
	for i in us.size():
		UiTable.row(
			ss, [[us[i]["name"], 360], [UnitSetup.type_name(us[i]), 260], [str(us[i]["members"].size()), 120]], i
		)
	if not soldiers.is_empty():
		UiTable.note(ss, "Soldats : " + ", ".join(soldiers.map(func(l: Lutin) -> String: return l.name)))
	var cats := {}
	for s: Dictionary in st().structures_in(e):
		var d := Structures.def(s["kind"])
		var cat := str(BuildCatalog.category_name(BuildCatalog.category_of(d)))
		var n := str(d.get("name", s["kind"]))
		var m: Dictionary = cats.get_or_add(cat, {})
		m[n] = int(m.get(n, 0)) + 1
	var bs := UiTable.section(_body, "Bâtiments et objets", cats.size(), open, refresh, false)
	UiTable.header(bs, [["Catégorie", 220], ["Contenu", 780]])
	var i := 0
	for cat: String in cats:
		var m: Dictionary = cats[cat]
		var txt := ", ".join(m.keys().map(func(k: String) -> String: return "%s ×%d" % [k, m[k]]))
		var lab := Label.new()
		lab.text = txt
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.add_theme_font_size_override("font_size", 15)
		UiTable.row(bs, [[cat, 220], [lab, 780]], i)
		i += 1


# --- onglet Ateliers -------------------------------------------------------------------------------
func _shops(e: Dictionary) -> void:
	var col: Colony = game.colony
	var prod: Production = game.production
	var rows := []
	for s: Dictionary in st().structures_in(e):
		if s["built"] and Structures.def(s["kind"]).has("station"):
			rows.append(s)
	var box := UiTable.section(_body, "Ateliers", rows.size(), open, refresh)
	UiTable.header(box, [["Atelier", 260], ["Ouvriers", 330], ["Commandes", 330], ["", 90]])
	for i in rows.size():
		var s: Dictionary = rows[i]
		var workers := Array(prod.staff.get(s["id"], [])).map(
			func(id: int) -> String: return col.find_lutin(id).name if col.find_lutin(id) != null else "?"
		)
		var orders := Array(prod.orders.get(s["id"], [])).map(
			func(o: Dictionary) -> String: return str(Production.recipe(o["recipe"]).get("name", o["recipe"]))
		)
		var cell: Vector3i = s["cell"]
		UiTable.row(
			box,
			[
				[Structures.def(s["kind"]).get("name", s["kind"]), 260],
				[", ".join(workers) if not workers.is_empty() else "personne", 330],
				[", ".join(orders) if not orders.is_empty() else "rien de commandé", 330],
				[UiTable.button("Voir", func() -> void: game.camera.focus(Vector3(cell))), 90]
			],
			i
		)
	UiTable.note(_body, "Affecter des lutins et passer commande : Gestion › Ateliers.")


func home_text(l: Lutin) -> String:
	if l.home.y < 0:
		return "sans logement"
	var s: Dictionary = game.structures.at(l.home)
	var r := RoomDetector.room_at(game.world, game.structures, l.home)
	var where := str(DataRegistry.find("rooms", "room_types", r["type"]).get("name", "")) if not r.is_empty() else ""
	return "%s%s" % [Structures.def(s.get("kind", "")).get("name", "lit"), " (%s)" % where if where != "" else ""]
