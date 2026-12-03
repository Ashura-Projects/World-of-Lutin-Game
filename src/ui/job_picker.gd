class_name JobPicker
extends RefCounted
## Choix du métier d'un lutin en menu déroulant (1.6) : métiers de base, métiers connus et métiers appris
## (formation). Chaque ligne dit ce qui manque (outil en réserve, formation). Un choix l'applique aussitôt.


## Métiers proposés à ce lutin, dans l'ordre de data/jobs.json.
static func choices(l: Lutin) -> Array:
	var out := []
	for j: Dictionary in DataRegistry.get_table("jobs").get("jobs", []):
		var id := str(j["id"])
		var base: bool = not j.has("requires_training") and int(j.get("phase", 1)) == 1
		var trained: bool = (
			l.trained.has(id) or (j.has("requires_training") and l.trained.has(str(j["requires_training"])))
		)
		if base or trained or l.jobs_known.has(id) or id == l.job:
			out.append(id)
	return out


## Menu déroulant : texte « Bûcheron · niv. 2 » (ou « — pas d'outil »), le métier actuel sélectionné.
static func make(game: Node, l: Lutin, on_done: Callable = Callable()) -> OptionButton:
	var ob := OptionButton.new()
	ob.custom_minimum_size = Vector2(320, 50)
	ob.add_theme_font_size_override("font_size", 19)
	ob.fit_to_longest_item = false
	ob.clip_text = true
	var ids := choices(l)
	var st: Stockpile = game.colony.stock
	for i in ids.size():
		var id: String = ids[i]
		var jd := DataRegistry.find("jobs", "jobs", id)
		var lvl := int(l.jobs_known.get(id, {}).get("level", 0))
		var txt := LutinSheet.job_name(id) + (" · niv. %d" % lvl if lvl > 0 else "")
		var tool = jd.get("tool")
		if id != l.job and tool != null and st.count(str(tool)) <= 0:
			txt += "  — pas de %s" % str(Stockpile._resource(str(tool)).get("name", tool)).to_lower()
		ob.add_item(txt, i)
		if id == l.job:
			ob.select(i)
	ob.item_selected.connect(_picked.bind(game, l, ids, ob, on_done))
	return ob


static func _picked(i: int, game: Node, l: Lutin, ids: Array, ob: OptionButton, on_done: Callable) -> void:
	var id: String = ids[i]
	var ok: bool = game.colony.change_job(l, id)
	if ok:
		EventBus.alert.emit("info", "%s devient %s (niveau %d)." % [l.name, LutinSheet.job_name(id), l.job_level()])
	else:
		EventBus.alert.emit(
			"alerte", "%s ne peut pas devenir %s (outil ou formation manquant)." % [l.name, LutinSheet.job_name(id)]
		)
		ob.select(ids.find(l.job))
	if on_done.is_valid():
		on_done.call()
