class_name SettlementPeople
extends RefCounted
## Onglet Habitants du menu Villages (1.6) : filtres en menus déroulants (lieu, âge, métier, soldats) puis un
## tableau : nom, âge, métier (menu déroulant : on le change ici), lieu, logement, travail, « Voir ».

const AGES := [["", "Tous âges"], ["baby", "Bébés"], ["child", "Enfants"], ["adult", "Adultes"], ["elder", "Anciens"]]


static func fill(p: SettlementsPanel, body: VBoxContainer) -> void:
	var game: Node = p.game
	var st := p.st()
	var col: Colony = game.colony
	var places := [[-1, "Tous les lieux"]]
	for e: Dictionary in st.items:
		places.append([e["id"], e["name"]])
	var jobs := [["", "Tous métiers"]]
	var seen := {}
	for l: Lutin in col.lutins:
		if not seen.has(l.job):
			seen[l.job] = true
			jobs.append([l.job, LutinSheet.job_name(l.job)])
	var f := HBoxContainer.new()
	f.add_theme_constant_override("separation", 8)
	body.add_child(f)
	f.add_child(UiTable.dropdown(places, p.f_place, func(v: Variant) -> void: _filter(p, "place", v), 240))
	f.add_child(UiTable.dropdown(AGES, p.f_age, func(v: Variant) -> void: _filter(p, "age", v), 180))
	f.add_child(UiTable.dropdown(jobs, p.f_job, func(v: Variant) -> void: _filter(p, "job", v), 220))
	var sold := [[false, "Tout le monde"], [true, "Soldats seulement"]]
	f.add_child(UiTable.dropdown(sold, p.f_soldiers, func(v: Variant) -> void: _filter(p, "soldiers", v), 220))
	var work := {}
	for sid: int in game.production.staff:
		for lid: int in game.production.staff[sid]:
			work[lid] = Structures.def(game.structures.items.get(sid, {}).get("kind", "")).get("name", "")
	UiTable.header(
		body, [["Nom", 150], ["Âge", 60], ["Métier", 260], ["Lieu", 150], ["Logement", 200], ["Travail", 130], ["", 80]]
	)
	var n := 0
	for l: Lutin in col.lutins:
		var place := st.of_lutin(l)
		if p.f_place >= 0 and int(place.get("id", -1)) != p.f_place:
			continue
		if p.f_age != "" and l.age_stage() != p.f_age:
			continue
		if p.f_job != "" and l.job != p.f_job:
			continue
		if p.f_soldiers and not (l.job == "soldier" or l.unit_id >= 0):
			continue
		var job: Control = JobPicker.make(game, l, p.refresh) if l.can_work() else _lab(LutinSheet.job_name(l.job))
		job.custom_minimum_size = Vector2(260, 40)
		UiTable.row(
			body,
			[
				[l.name, 150],
				["%d a." % (l.age_days / 20), 60],
				[job, 260],
				[place.get("name", "hors village"), 150],
				[p.home_text(l), 200],
				[work.get(l.id, "—"), 130],
				[UiTable.button("Voir", _show.bind(p, l), 80), 80]
			],
			n
		)
		n += 1
	UiTable.note(body, "%d lutin(s)." % n)


static func _lab(t: String) -> Label:
	var l := Label.new()
	l.text = t
	return l


static func _show(p: SettlementsPanel, l: Lutin) -> void:
	p.visible = false
	p.game.hud.show_lutin(l)
	p.game.camera.focus(l.pos)


static func _filter(p: SettlementsPanel, key: String, v: Variant) -> void:
	match key:
		"place":
			p.f_place = int(v)
		"age":
			p.f_age = str(v)
		"job":
			p.f_job = str(v)
		"soldiers":
			p.f_soldiers = bool(v)
	p.refresh()
