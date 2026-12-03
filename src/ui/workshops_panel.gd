class_name WorkshopsPanel
extends PanelContainer
## Menu Gestion : ateliers construits, leurs commandes (« faire N » / « garder N ») et le panneau d'affectation
## lutin → bâtiment (l'outil est pris automatiquement), mode auto par bâtiment.

var game: Node
var _list: VBoxContainer
var _open: Dictionary = {}  # ateliers dépliés


func setup(g: Node) -> void:
	game = g
	add_theme_stylebox_override("panel", UiStyle.box(UiStyle.IRON, UiStyle.GOLD, 3, 10))
	custom_minimum_size = Vector2(900, 0)
	var v := VBoxContainer.new()
	add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var title := UiStyle.title_label("Ateliers et affectation", 30)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var dash := Button.new()
	dash.text = "Tableau de bord"
	dash.custom_minimum_size = Vector2(240, 50)
	dash.pressed.connect(func() -> void: game.hud.toggle_dashboard())
	head.add_child(dash)
	var res := Button.new()
	res.text = "Recherche"
	res.custom_minimum_size = Vector2(170, 50)
	res.pressed.connect(func() -> void: game.hud.toggle_research())
	head.add_child(res)
	var fac := Button.new()
	fac.text = "Faction"
	fac.custom_minimum_size = Vector2(150, 50)
	fac.pressed.connect(func() -> void: game.hud.open_faction())
	head.add_child(fac)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(880, 420)
	v.add_child(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.custom_minimum_size = Vector2(860, 0)
	_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_list)


func refresh() -> void:
	reset_size.call_deferred()
	for c in _list.get_children():
		c.queue_free()
	var prod: Production = game.production
	var stations := prod.stations()
	if stations.is_empty():
		UiTable.note(_list, "Aucun atelier construit (Construire › Ateliers : établi, moulin, four, puits…).")
	for s: Dictionary in stations:
		_station(prod, s)


## Un atelier = une section repliable : postes et mode auto, ouvriers (✕ pour retirer, menu pour ajouter),
## commandes (une ligne par recette, quantité à garder en menu déroulant).
func _station(prod: Production, s: Dictionary) -> void:
	var d := Structures.def(s["kind"])
	var sid: int = s["id"]
	var staff: Array = prod.staff.get(sid, [])
	var title := "%s — %d/%d poste(s)" % [d.get("name", s["kind"]), staff.size(), int(d.get("staff", 1))]
	var box := UiTable.section(_list, title, -1, _open, refresh, false)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	box.add_child(top)
	var autos := [[false, "Affectation : manuelle"], [true, "Affectation : automatique"]]
	top.add_child(
		UiTable.dropdown(autos, bool(prod.auto.get(sid, false)), func(v: Variant) -> void: _set_auto(sid, v), 300)
	)
	var others := [[-1, "Ajouter un lutin…"]]
	for l: Lutin in game.colony.lutins:
		if not staff.has(l.id) and l.can_work():
			others.append([l.id, "%s (%s)" % [l.name, LutinSheet.job_name(l.job)]])
	top.add_child(UiTable.dropdown(others, -1, func(v: Variant) -> void: _add_staff(sid, int(v)), 320))
	top.add_child(UiTable.button("Voir", func() -> void: game.camera.focus(Vector3(s["cell"])), 90))
	for i in staff.size():
		var l: Lutin = game.colony.find_lutin(int(staff[i]))
		if l == null:
			continue
		var lid := l.id
		UiTable.row(
			box,
			[
				[l.name, 220],
				["%s niv. %d" % [LutinSheet.job_name(l.job), l.job_level()], 300],
				[UiTable.button("✕ Retirer", func() -> void: _remove_staff(sid, lid), 130), 130]
			],
			i
		)
	var recs := Production.recipes_for(d.get("station", ""))
	if recs.is_empty():
		return
	UiTable.header(box, [["Recette", 330], ["Il faut", 360], ["Commande", 220]])
	var steps := [[0, "—"], [5, "Garder 5"], [10, "Garder 10"], [20, "Garder 20"], [50, "Garder 50"]]
	for i in recs.size():
		var r: Dictionary = recs[i]
		var rid := str(r["id"])
		var cur := _order_of(prod, sid, rid)
		var need := []
		for k: String in r.get("in", {}):
			need.append("%d %s" % [int(r["in"][k]), str(Stockpile._resource(k).get("name", k)).to_lower()])
		UiTable.row(
			box,
			[
				[str(r.get("name", rid)), 330],
				[", ".join(need) if not need.is_empty() else "—", 360],
				[
					UiTable.dropdown(
						steps, int(cur.get("n", 0)), func(v: Variant) -> void: _set_order(sid, rid, int(v)), 220
					),
					220
				]
			],
			i
		)


func _set_auto(sid: int, v: Variant) -> void:
	game.production.auto[sid] = bool(v)
	refresh()


func _add_staff(sid: int, lid: int) -> void:
	var l: Lutin = game.colony.find_lutin(lid)
	if l != null and not game.production.assign_staff(sid, l):
		EventBus.alert.emit("alerte", "%s ne peut pas prendre ce poste (outil ou formation manquant)." % l.name)
	refresh()


func _remove_staff(sid: int, lid: int) -> void:
	game.production.staff.get(sid, []).erase(lid)
	refresh()


## Quantité à garder en stock (0 = pas de commande).
func _set_order(sid: int, rid: String, n: int) -> void:
	var prod: Production = game.production
	var o := _order_of(prod, sid, rid)
	if n <= 0:
		if not o.is_empty():
			prod.orders[sid].erase(o)
	elif o.is_empty():
		prod.add_order(sid, rid, "keep", n)
	else:
		o["mode"] = "keep"
		o["n"] = n
	refresh()


static func _order_of(prod: Production, sid: int, rid: String) -> Dictionary:
	for o: Dictionary in prod.orders.get(sid, []):
		if o["recipe"] == rid:
			return o
	return {}
