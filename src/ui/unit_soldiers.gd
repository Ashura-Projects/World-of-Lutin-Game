class_name UnitSoldiers
extends RefCounted
## Section Soldats du menu Unité (1.6) : ajouter un lutin (menu déroulant des adultes libres), puis un tableau —
## nom et rôle, niveau et XP de combat, force / agilité / robustesse, PV, arme, monture, sous-unité, « Retirer ».


static func fill(ed: UnitEditor, body: VBoxContainer, u: Dictionary) -> void:
	var game: Node = ed.game
	var box := UiTable.section(body, "Soldats", u["members"].size(), ed.open_sections, ed.refresh)
	var free := [[-1, "＋ Ajouter un lutin à l'unité…"]]
	for l: Lutin in game.colony.lutins:
		if l.can_work() and l.jailed.y < 0 and not u["members"].has(l.id):
			var where := (
				" (unité : %s)" % game.sim.units.units[l.unit_id]["name"] if game.sim.units.units.has(l.unit_id) else ""
			)
			free.append([l.id, "%s — %s%s" % [l.name, LutinSheet.job_name(l.job), where]])
	box.add_child(UiTable.dropdown(free, -1, func(v: Variant) -> void: _add(ed, u, int(v)), 520))
	UiTable.header(
		box,
		[
			["Soldat", 190],
			["Combat", 130],
			["F / A / R", 100],
			["PV", 110],
			["Arme", 150],
			["Monture", 130],
			["Groupe", 130],
			["", 90]
		]
	)
	var n := UnitSetup.max_squads(ed.units(), u)
	var i := 0
	for m: int in u["members"]:
		var l: Lutin = game.colony.find_lutin(m)
		if l == null:
			continue
		var g: Dictionary = u["gear"].get(m, {})
		var weapons := [["default", "Comme l'unité"]]
		for k in range(1, UnitSetup.WEAPONS.size()):
			weapons.append([UnitSetup.WEAPONS[k][0], UnitSetup.WEAPONS[k][1]])
		var mounts := [["default", "Comme l'unité"], ["foot", "À pied"], ["horse", "À cheval"]]
		var squads := []
		for s in n:
			squads.append([s, "Commandant" if s == 0 else "Groupe %d" % s])
		var hp := VBoxContainer.new()
		hp.add_child(UnitEditor.xp_bar(l.hp, Soldiering.max_hp(l), 100, "a8443a"))
		var hl := Label.new()
		hl.text = "%d / %d" % [int(l.hp), int(Soldiering.max_hp(l))]
		hl.add_theme_font_size_override("font_size", 13)
		hp.add_child(hl)
		var cx := VBoxContainer.new()
		var clvl := int(l.combat_xp / maxf(1.0, float(Soldiering.cfg().get("combat_xp_per_level", 50))))
		var cl := Label.new()
		cl.text = "niv. %d · %d XP" % [clvl, int(l.combat_xp)]
		cl.add_theme_font_size_override("font_size", 14)
		cx.add_child(cl)
		UiTable.row(
			box,
			[
				["%s%s" % [l.name, _role(u, l)], 190],
				[cx, 130],
				[
					(
						"%d / %d / %d"
						% [
							Soldiering.drill_level(l, "force"),
							Soldiering.drill_level(l, "agility"),
							Soldiering.drill_level(l, "robust")
						]
					),
					100
				],
				[hp, 110],
				[
					UiTable.dropdown(
						weapons, g.get("weapon", "default"), func(v: Variant) -> void: _gear(ed, u, m, "weapon", v), 150
					),
					150
				],
				[
					UiTable.dropdown(
						mounts, g.get("mount", "default"), func(v: Variant) -> void: _gear(ed, u, m, "mount", v), 130
					),
					130
				],
				[
					UiTable.dropdown(
						squads,
						mini(UnitSetup.squad_of(u, m), n - 1),
						func(v: Variant) -> void: _squad(ed, u, m, int(v)),
						130
					),
					130
				],
				[UiTable.button("Retirer", func() -> void: _remove(ed, l), 90), 90]
			],
			i
		)
		i += 1


static func _role(u: Dictionary, l: Lutin) -> String:
	if int(u["captain"]) == l.id:
		return " ★"
	for r: Array in [["cook", " (cuisinier)"], ["hunter", " (chasseur)"], ["doctor", " (médecin)"]]:
		if int(u.get(r[0], -1)) == l.id:
			return r[1]
	return ""


static func _add(ed: UnitEditor, u: Dictionary, lid: int) -> void:
	if lid < 0:
		return
	var l: Lutin = ed.game.colony.find_lutin(lid)
	if not ed.units().add_member(int(u["id"]), l):
		EventBus.alert.emit(
			"alerte", "Impossible d'ajouter %s (unité pleine ?)." % (l.name if l != null else "ce lutin")
		)
	ed.refresh.call_deferred()


static func _remove(ed: UnitEditor, l: Lutin) -> void:
	ed.units().remove_member(l)
	ed.refresh.call_deferred()


static func _gear(ed: UnitEditor, u: Dictionary, m: int, key: String, v: Variant) -> void:
	UnitSetup.set_gear(ed.units(), u, m, key, str(v))
	ed.refresh.call_deferred()


static func _squad(ed: UnitEditor, u: Dictionary, m: int, s: int) -> void:
	UnitSetup.set_squad(ed.units(), u, m, s)
	ed.refresh.call_deferred()
