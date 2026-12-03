class_name UnitEditor
extends PanelContainer
## Gérer une unité (1.4, réorganisé en 1.6) en sections aérées et repliables : en-tête (nom, type, commandant et
## son Commandement avec barre d'XP), Équipement (arme, monture, catapulte), Entraînement (qualité travaillée et
## moyennes), Rôles (cuisinier, chasseur, médecin, lieutenants, gardes), puis Soldats : ajouter un lutin (menu
## déroulant), et pour chacun son niveau de combat, ses qualités, ses PV, son arme, sa monture, sa sous-unité et
## « Retirer ». « Dissoudre l'unité » en bas.

var game: Node
var uid: int = -1
var open_sections: Dictionary = {}
var _body: VBoxContainer


func setup(g: Node) -> void:
	game = g
	add_theme_stylebox_override("panel", UiStyle.box(UiStyle.IRON, UiStyle.GOLD, 3, 10))
	custom_minimum_size = Vector2(1110, 0)
	var v := VBoxContainer.new()
	add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var t := UiStyle.title_label("Gérer l'unité", 26)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)  # la croix ✕ est ajoutée par HudWindows
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1090, 460)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)  # aéré entre les sections
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_body)
	visible = false


func open(id: int) -> void:
	uid = id
	visible = true
	refresh()


func units() -> Units:
	return game.sim.units


func refresh() -> void:
	reset_size.call_deferred()
	for c in _body.get_children():
		c.queue_free()
	var u: Dictionary = units().units.get(uid, {})
	if u.is_empty():
		visible = false
		return
	_head(u)
	_gear(u)
	_training(u)
	_roles(u)
	UnitSoldiers.fill(self, _body, u)
	var end := HBoxContainer.new()
	_body.add_child(end)
	var dis := UiTable.button("Dissoudre l'unité", func() -> void: _disband(u), 260)
	end.add_child(dis)


# --- en-tête -------------------------------------------------------------------------------------
func _head(u: Dictionary) -> void:
	var cap: Lutin = game.colony.find_lutin(int(u["captain"]))
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiStyle.box(Color(0.16, 0.12, 0.1, 0.95), UiStyle.GOLD_D, 1, 8))
	_body.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	v.add_child(r)
	var name := LineEdit.new()
	name.text = str(u["name"])
	name.custom_minimum_size = Vector2(340, 44)
	name.text_submitted.connect(func(t: String) -> void: u["name"] = t)
	r.add_child(name)
	var types := []
	for t: String in UnitSetup.TYPES:
		types.append([t, "Type : " + str(UnitSetup.TYPES[t]["name"])])
	r.add_child(
		UiTable.dropdown(
			types, u["type"], func(t: Variant) -> void: _do(UnitSetup.set_type.bind(units(), u, str(t))), 280
		)
	)
	var cnt := Label.new()
	cnt.text = (
		"%d / %d soldats"
		% [u["members"].size(), int(DataRegistry.get_table("realm").get("units", {}).get("max_members", 12))]
	)
	cnt.add_theme_font_size_override("font_size", 18)
	r.add_child(cnt)
	if cap == null:
		return
	var lvl := Soldiering.skill_level(cap, "command")
	var k: Dictionary = cap.skills.get("command", {"xp": 0.0})
	var per := float(Soldiering.cfg().get("skill_xp_per_level", 60)) * (lvl + 1)
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 10)
	v.add_child(r2)
	var who := Label.new()
	who.text = "★ Commandant : %s — Commandement niv. %d" % [cap.name, lvl]
	who.add_theme_color_override("font_color", UiStyle.GOLD)
	who.add_theme_font_size_override("font_size", 18)
	r2.add_child(who)
	r2.add_child(xp_bar(float(k.get("xp", 0.0)), per, 220))
	var nxt := Label.new()
	nxt.text = "%d / %d XP · sous-unités : %d" % [int(k.get("xp", 0.0)), int(per), UnitSetup.max_squads(units(), u)]
	nxt.add_theme_color_override("font_color", UiStyle.TXT_D)
	r2.add_child(nxt)


## Barre d'expérience (ou de PV) dorée.
static func xp_bar(v: float, mx: float, w: float, c: String = "c49e54") -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(w, 18)
	b.show_percentage = false
	b.max_value = maxf(1.0, mx)
	b.value = v
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(c)
	b.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("141212")
	bg.border_color = UiStyle.GOLD_D
	bg.set_border_width_all(1)
	b.add_theme_stylebox_override("background", bg)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


# --- équipement ----------------------------------------------------------------------------------
func _gear(u: Dictionary) -> void:
	var col: Colony = game.colony
	var box := UiTable.section(_body, "Équipement de l'unité", -1, open_sections, refresh)
	var weapons := []
	for w: Array in UnitSetup.WEAPONS:
		weapons.append([w[0], "%s (%d en réserve)" % [w[1], col.stock.count(w[0])] if w[0] != "" else str(w[1])])
	var mounts := [["foot", "À pied"], ["horse", "À cheval"]]
	UiTable.row(
		box,
		[
			["Arme", 200],
			[UiTable.dropdown(weapons, u["weapon"], func(v: Variant) -> void: _set_all(u, "weapon", str(v)), 360), 360]
		],
		0
	)
	UiTable.row(
		box,
		[
			["Monture", 200],
			[UiTable.dropdown(mounts, u["mount"], func(v: Variant) -> void: _set_all(u, "mount", str(v)), 360), 360]
		],
		1
	)
	var cat := "aucune" if int(u["catapult_id"]) < 0 else "servie (n° %d)" % int(u["catapult_id"])
	var cb := UiTable.button(
		"Prendre la plus proche" if int(u["catapult_id"]) < 0 else "La laisser",
		func() -> void: _do(_toggle_catapult.bind(u)),
		260
	)
	UiTable.row(box, [["Catapulte / canon", 200], [cat, 160], [cb, 260]], 2)


# --- entraînement --------------------------------------------------------------------------------
func _training(u: Dictionary) -> void:
	var box := UiTable.section(_body, "Entraînement", -1, open_sections, refresh)
	var stats := []
	for s: String in Soldiering.STATS:
		stats.append([s, "Travailler : " + str(Soldiering.STAT_NAMES[s])])
	var go := UiTable.button("▶ Aller s'entraîner", func() -> void: _do(units().command.bind(uid, "train")), 240)
	UiTable.row(
		box,
		[
			[
				UiTable.dropdown(
					stats, u["train"], func(v: Variant) -> void: _do(func() -> void: u["train"] = str(v)), 320
				),
				320
			],
			[go, 240]
		],
		0
	)
	var i := 1
	for s: String in Soldiering.STATS:
		var tot := 0.0
		for m: int in u["members"]:
			var l: Lutin = game.colony.find_lutin(m)
			if l != null:
				tot += Soldiering.drill_level(l, s)
		var avg := tot / maxf(1.0, u["members"].size())
		var mx := float(Soldiering.cfg().get("max_level", 10))
		UiTable.row(
			box,
			[
				["Moyenne " + str(Soldiering.STAT_NAMES[s]).to_lower(), 260],
				[xp_bar(avg, mx, 300, "60844a"), 300],
				["%.1f / %d" % [avg, int(mx)], 120]
			],
			i
		)
		i += 1


# --- rôles ---------------------------------------------------------------------------------------
func _roles(u: Dictionary) -> void:
	var n := UnitSetup.max_squads(units(), u)
	var box := UiTable.section(_body, "Rôles et sous-unités", n - 1, open_sections, refresh, false)
	var i := 0
	for role: Array in [
		["cook", "Cuisinier", "cooking"], ["hunter", "Chasseur", "hunting"], ["doctor", "Médecin", "medicine"]
	]:
		var cur := int(u.get(role[0], -1))
		var who: Lutin = game.colony.find_lutin(cur)
		var lvl := "niv. %d" % Soldiering.skill_level(who, str(role[2])) if who != null else ""
		UiTable.row(
			box,
			[
				[role[1], 200],
				[_member_pick(u, cur, func(lid: int) -> void: UnitSetup.set_role(u, str(role[0]), lid)), 320],
				[lvl, 120]
			],
			i
		)
		i += 1
	for sq in range(1, n):
		var cnt := Array(u["members"]).filter(func(m: int) -> bool: return UnitSetup.squad_of(u, m) == sq).size()
		var pick := _member_pick(
			u, UnitSetup.lieutenant_of(u, sq), func(lid: int) -> void: UnitSetup.set_lieutenant(units(), u, sq, lid)
		)
		UiTable.row(box, [["Lieutenant %d" % sq, 200], [pick, 320], ["%d soldat(s)" % cnt, 160]], i)
		i += 1
	var g := FieldCamp.clamp_guards(int(u.get("guards", 2)))
	var guards := []
	for k in range(1, 11):
		guards.append([k, "%d le jour + %d la nuit" % [k, k]])
	UiTable.row(
		box,
		[
			["Gardes du camp", 200],
			[
				UiTable.dropdown(
					guards,
					g,
					func(v: Variant) -> void: _do(func() -> void: u["guards"] = FieldCamp.clamp_guards(int(v))),
					320
				),
				320
			]
		],
		i
	)


## Menu déroulant des membres (« aucun » = -1).
func _member_pick(u: Dictionary, current: int, cb: Callable) -> OptionButton:
	var items := [[-1, "— aucun —"]]
	for m: int in u["members"]:
		var l: Lutin = game.colony.find_lutin(m)
		if l != null:
			items.append([m, l.name])
	return UiTable.dropdown(items, current, func(v: Variant) -> void: _do(cb.bind(int(v))), 320)


func _set_all(u: Dictionary, key: String, value: String) -> void:
	u[key] = value
	if key == "weapon":
		u["type"] = "mixed" if value == "" else u["type"]
	UnitSetup.apply(units(), u)
	refresh()


func _toggle_catapult(u: Dictionary) -> void:
	if int(u["catapult_id"]) >= 0:
		u["catapult_id"] = -1
	else:
		u["catapult_id"] = UnitSetup._free_catapult(units(), u)
		if int(u["catapult_id"]) < 0:
			EventBus.alert.emit("alerte", "Aucune catapulte libre (Construire › Défense).")


func _disband(u: Dictionary) -> void:
	units().disband(int(u["id"]))
	EventBus.alert.emit("info", "Unité dissoute : ses lutins reprennent leur vie.")
	visible = false


func _do(cb: Callable) -> void:
	cb.call()
	refresh.call_deferred()
