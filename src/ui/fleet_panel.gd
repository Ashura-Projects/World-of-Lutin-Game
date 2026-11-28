class_name FleetPanel
extends PanelContainer
## Flotte (1.5) : vos navires, comme le menu des unités. Pour le navire choisi : état (coque, chantier, cale),
## ordres (aller, attaquer, accoster, jeter l'ancre), équipage poste par poste (capitaine, timonier, vigie,
## canonniers, matelots, cuisinier de bord) et, à quai, le commerce (vendre, acheter, décharger, vivres).

var game: Node
var ship_id: int = -1
var _list: HBoxContainer
var _body: VBoxContainer


func setup(g: Node) -> void:
	game = g
	add_theme_stylebox_override("panel", UiStyle.box(UiStyle.IRON, UiStyle.GOLD, 3, 10))
	custom_minimum_size = Vector2(1080, 0)
	var v := VBoxContainer.new()
	add_child(v)
	v.add_child(UiStyle.title_label("Flotte", 26))
	_list = HBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	v.add_child(_list)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1060, 440)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 5)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_body)
	visible = false


func _ships() -> Ships:
	return game.sim.ships


func open(id: int = -1) -> void:
	if id >= 0:
		ship_id = id
	visible = true
	refresh()


func refresh() -> void:
	for c in _list.get_children():
		c.queue_free()
	for c in _body.get_children():
		c.queue_free()
	var mine := _ships().ships.values().filter(func(s: Dictionary) -> bool: return s["owner"] == "player")
	if mine.is_empty():
		_label("Aucun navire. Construisez un chantier naval au bord de l'eau (Construire › Port et chantier naval),")
		_label("touchez-le puis « Concevoir un navire ».")
		return
	if not _ships().ships.has(ship_id) or _ships().ships[ship_id]["owner"] != "player":
		ship_id = int(mine[0]["id"])
	for s: Dictionary in mine:
		var b := Button.new()
		b.text = str(s["name"])
		b.custom_minimum_size = Vector2(170, 46)
		b.clip_text = true
		var sid: int = s["id"]
		b.pressed.connect(func() -> void: open(sid))
		if sid == ship_id:
			b.add_theme_stylebox_override("normal", UiStyle.box(UiStyle.BLOOD, UiStyle.GOLD, 2, 6))
		_list.add_child(b)
	var sh: Dictionary = _ships().ships[ship_id]
	var d: Dictionary = sh["design"]
	var state := "à l'eau" + (" (à quai)" if sh.get("docked", false) else "")
	if sh["state"] == "building":
		var pct := int(100.0 * float(sh["progress"]) / maxf(1.0, float(sh["work_total"])))
		state = "en chantier %d %%" % pct + ("" if sh["paid"] else " — il manque des matériaux")
	_label(
		(
			"%s — %s · %s · coque %d/%d · cale %d/%d · vitesse %.1f"
			% [
				sh["name"],
				ShipDesign.class_name_of(d),
				state,
				int(sh["hp"]),
				int(ShipDesign.max_hp(d)),
				_ships().cargo_count(sh),
				ShipDesign.cargo_capacity(d),
				_ships().speed_of(sh)
			]
		),
		18,
		UiStyle.GOLD
	)
	if sh["state"] != "afloat":
		if game.sim.rules.free_build or game.sim.rules.free_ships:
			_buttons([["Débug : finir le navire", func() -> void: _ships().finish_now(ship_id)]])
		return
	_label("Ordres", 19, UiStyle.GOLD)
	if Rowboats.is_boat(sh):
		_boat_orders(sh)
	else:
		_buttons(
			[
				["⬇ Aller (touchez l'eau)", _pick.bind("move")],
				["⚔ Attaquer (touchez un navire)", _pick.bind("attack")],
				["⚓ Accoster (touchez le quai)", _pick.bind("dock")],
				["✋ Jeter l'ancre", func() -> void: _say(_ships().order(ship_id, "anchor"))],
				["⌖ Voir", func() -> void: game.camera.focus(sh["pos"])]
			]
		)
		_label("Barques à bord : %d / %d" % [Rowboats.aboard(sh), Rowboats.carried(d)], 17)
		_buttons(
			[["Mettre une barque à l'eau", _launch.bind(sh, 0)], ["Descendre 4 marins en barque", _launch.bind(sh, 4)]]
		)
	_cargo(sh)
	_crew(sh)


func _cargo(sh: Dictionary) -> void:
	var ports: Ports = game.sim.ports
	var parts := PackedStringArray()
	for k: String in sh["cargo"]:
		parts.append("%d %s" % [int(sh["cargo"][k]), str(Stockpile._resource(k).get("name", k)).to_lower()])
	_label("Cale : " + (", ".join(parts) if not parts.is_empty() else "vide"), 16)
	var port := ports.port_near(sh)
	var acts := [["Charger des vivres", func() -> void: _say(ports.load_supplies(sh))]]
	if sh.get("docked", false) or port.get("kind", "") == "player":
		acts.append(["Décharger à la réserve", func() -> void: _say(ports.unload_to_stock(sh))])
	if port.get("kind", "") == "npc":
		_label("Port marchand : %s" % port["name"], 17, UiStyle.GOLD)
		acts.append(["Vendre la cargaison", func() -> void: _say(ports.sell_cargo(sh))])
		for id: String in ["iron_ingot", "cloth", "glass", "bread", "sail_canvas"]:
			acts.append(
				[
					"Acheter 10 %s" % str(Stockpile._resource(id).get("name", id)).to_lower(),
					func() -> void: _say(ports.buy(sh, id, 10))
				]
			)
	_buttons(acts)


func _crew(sh: Dictionary) -> void:
	var ships := _ships()
	_label(
		(
			"Équipage : %d / %d (un hamac par matelot + le capitaine) · à bord : %d"
			% [sh["crew"].size(), ShipCrew.capacity(sh), ShipCrew.aboard(ships, sh).size()]
		),
		19,
		UiStyle.GOLD
	)
	_buttons(
		[
			["Équipage automatique", func() -> void: _say("%d marins désignés." % ShipCrew.auto_fill(ships, sh))],
			["Tous débarquent", func() -> void: _do(func() -> void: ShipCrew.disembark_all(ships, sh))],
			["Embarquer l'équipage (à quai)", func() -> void: _do(func() -> void: sh.erase("shore_leave"))]
		]
	)
	for p: Array in ShipDesign.posts(sh["design"]):
		var post: String = p[0]
		var members := []
		for k: int in sh["crew"]:
			if sh["crew"][k] == post:
				members.append(k)
		for i in int(p[1]):
			var r := HBoxContainer.new()
			_body.add_child(r)
			var l := Label.new()
			l.text = (
				"%s %d :" % [ShipCrew.post_name(post), i + 1] if int(p[1]) > 1 else "%s :" % ShipCrew.post_name(post)
			)
			l.custom_minimum_size = Vector2(190, 0)
			r.add_child(l)
			_pick_lutin(r, sh, post, int(members[i]) if i < members.size() else -1)


## Liste déroulante des lutins pour un poste.
func _pick_lutin(row: HBoxContainer, sh: Dictionary, post: String, current: int) -> void:
	var o := OptionButton.new()
	o.custom_minimum_size = Vector2(320, 44)
	o.add_item("— libre —", 0)
	var i := 1
	for l: Lutin in game.colony.lutins:
		if not l.can_work():
			continue
		var tag := " ⚓" if l.ship_id == int(sh["id"]) else ""
		var lvl := Soldiering.skill_level(l, "gunnery") if post == "gunner" else l.job_level(l.job)
		o.add_item("%s%s (niv. %d)" % [l.name, tag, lvl], l.id + 1)
		if l.id == current:
			o.select(i)
		i += 1
	o.item_selected.connect(
		func(idx: int) -> void:
			var lid := o.get_item_id(idx) - 1
			if lid < 0 and current >= 0:
				_say(ShipCrew.assign(_ships(), sh, game.colony.find_lutin(current), ""))
			elif lid >= 0:
				if current >= 0 and current != lid:
					ShipCrew.assign(_ships(), sh, game.colony.find_lutin(current), "")
				_say(ShipCrew.assign(_ships(), sh, game.colony.find_lutin(lid), post))
	)
	row.add_child(o)


## Barque : aller, accoster, rejoindre son navire, pêcher sur un banc, prendre l'équipage resté à terre.
func _boat_orders(b: Dictionary) -> void:
	var items := [
		["⬇ Aller (touchez l'eau)", _pick.bind("move")],
		["⚓ Accoster (touchez la rive)", _pick.bind("dock")],
		["🐟 Pêcher (touchez un banc)", _pick.bind("fish")],
		["⛵ Rejoindre un navire (touchez-le)", _pick.bind("join")],
		["⌖ Voir", func() -> void: game.camera.focus(b["pos"])]
	]
	if int(b.get("parent", -1)) >= 0:
		items.append(
			[
				"Prendre l'équipage resté à terre",
				func() -> void: _say("%d marins montent dans la barque." % Rowboats.take_shore_crew(_ships(), b))
			]
		)
	_buttons(items)
	_label("4 places : rameurs, passagers ou pêcheurs (les pêcheurs pêchent deux fois plus vite).", 15, UiStyle.TXT_D)


func _launch(sh: Dictionary, crew: int) -> void:
	var r: Variant = Rowboats.launch(_ships(), sh, crew)
	if r is String:
		_say(r)
	else:
		open(int(r))


func _pick(kind: String) -> void:
	var prompts := {
		"move": "Touchez l'eau où aller",
		"attack": "Touchez le navire à attaquer",
		"dock": "Touchez le quai",
		"fish": "Touchez le banc de poissons",
		"join": "Touchez le navire à rejoindre"
	}
	visible = false
	var sid := ship_id
	game.hud.windows.pick_cell(
		prompts[kind],
		func(c: Vector3i) -> void:
			var col := Vector2i(c.x, c.z)
			var target := -1
			if kind == "attack":
				var t := _ships().nearest(c, 6.0, "")
				if t.is_empty() or t["owner"] == "player":
					EventBus.alert.emit("alerte", "Pas de navire ennemi ici.")
					return
				target = int(t["id"])
			elif kind == "join":
				var t := _ships().nearest(c, 10.0, "player")
				if t.is_empty() or Rowboats.is_boat(t):
					EventBus.alert.emit("alerte", "Pas de navire ici.")
					return
				target = int(t["id"])
			var msg := _ships().order(sid, kind, col, target)
			EventBus.alert.emit("info" if msg == "" else "alerte", msg if msg != "" else "Ordre donné.")
	)


func _say(t: String) -> void:
	if t != "":
		EventBus.alert.emit("info", t)
	refresh.call_deferred()


func _do(cb: Callable) -> void:
	cb.call()
	refresh.call_deferred()


func _label(t: String, size: int = 17, c: Color = UiStyle.TXT) -> void:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(1040, 0)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	_body.add_child(l)


func _buttons(items: Array) -> void:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	_body.add_child(flow)
	for it: Array in items:
		var b := Button.new()
		b.text = it[0]
		b.custom_minimum_size = Vector2(200, 48)
		b.add_theme_font_size_override("font_size", 15)
		b.pressed.connect(it[1])
		flow.add_child(b)
