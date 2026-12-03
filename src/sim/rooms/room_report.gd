class_name RoomReport
extends RefCounted
## Détail d'une pièce (1.6) pour les menus : objets qu'elle contient, ce que demande son type (✓ / ✗), son bonus,
## sa décoration, et les pièces « plus hautes » qu'elle pourrait devenir avec un ou deux objets de plus.

const BONUS_NAMES := {
	"mood": "moral %+d",
	"cooking_speed": "cuisine %+d %%",
	"crafting_speed": "fabrication %+d %%",
	"spoil_rate": "pourriture %+d %%",
}


## Ce que demande un type de pièce : [[tag, nombre], …].
static func needs(r: Dictionary) -> Array:
	var out := []
	for t: String in r.get("requires", []):
		out.append([t, maxi(1, int(r.get("min_beds", 1))) if t == "bed" else 1])
	if r.has("requires_any_tag"):
		out.append([str(r["requires_any_tag"]), 1])
	var counts: Dictionary = r.get("min_counts", {})
	for t: String in counts:
		out.append([t, int(counts[t])])
	return out


static func tag_name(t: String) -> String:
	return str(DataRegistry.get_table("rooms").get("menu", {}).get("tag_names", {}).get(t, t))


## Détail de la pièce trouvée par RoomDetector.room_at.
static func details(structures: Structures, room: Dictionary) -> Dictionary:
	var cfg := DataRegistry.get_table("rooms")
	var type := str(room.get("type", "empty"))
	var def := DataRegistry.find("rooms", "room_types", type)
	var tags: Array = room.get("tags", [])
	var items := {}
	var beds := 0
	var decor := 0
	for s: Dictionary in structures.items.values():
		if not s["built"] or not room["cells"].has(s["cell"]):
			continue
		var d := Structures.def(s["kind"])
		var n := str(d.get("name", s["kind"]))
		items[n] = int(items.get(n, 0)) + 1
		beds += int(d.get("sleeps", 0) > 0)
		decor += int(Array(d.get("tags", [])).has("decor"))
	var need := []
	for n: Array in needs(def):
		need.append(["%d %s" % [n[1], tag_name(n[0])], tags.count(n[0]) >= int(n[1])])
	var bonus := []
	for k: String in def.get("bonus", {}):
		var v := float(def["bonus"][k])
		bonus.append(str(BONUS_NAMES.get(k, k + " %+d")) % roundi(v * 100.0 if absf(v) < 1.0 and k != "mood" else v))
	var dcfg: Dictionary = cfg.get("decor", {})
	var dmood := mini(decor, int(dcfg.get("max_items", 8))) * int(dcfg.get("mood_per_item", 2))
	var mark := str(room.get("mark", ""))
	var name := str(def.get("name", type))
	if mark != "" and type != mark:
		name = "%s (en préparation)" % str(DataRegistry.find("rooms", "room_types", mark).get("name", mark))
		def = DataRegistry.find("rooms", "room_types", mark)  # ce que demande son affectation
		need = []
		for n: Array in needs(def):
			need.append(["%d %s" % [n[1], tag_name(n[0])], tags.count(n[0]) >= int(n[1])])
	return {
		"type": type,
		"mark": mark,
		"missing": room.get("missing", []),
		"name": name,
		"size": room["cells"].size(),
		"beds": beds,
		"items": items,
		"need": need,
		"bonus": bonus,
		"decor": decor,
		"decor_mood": dmood,
		"next": upgrades(tags, int(def.get("priority", 0))),
	}


## Pièces de priorité plus haute qu'il manque de peu d'atteindre : [[nom, « il manque … »], …] (au plus 3).
static func upgrades(tags: Array, prio: int) -> Array:
	var out := []
	for r: Dictionary in DataRegistry.get_table("rooms").get("room_types", []):
		if int(r.get("priority", 0)) <= prio:
			continue
		var miss := []
		for n: Array in needs(r):
			var have := tags.count(n[0])
			if have < int(n[1]):
				miss.append("%d %s" % [int(n[1]) - have, tag_name(n[0])])
		if not miss.is_empty() and miss.size() <= 2:
			out.append([str(r["name"]), ", ".join(miss)])
	out.sort_custom(func(a: Array, b: Array) -> bool: return str(a[1]).length() < str(b[1]).length())
	return out.slice(0, 3)
