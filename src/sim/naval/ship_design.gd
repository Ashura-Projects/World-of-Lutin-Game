class_name ShipDesign
extends RefCounted
## Plan d'un navire (1.5) : longueur (5 à 30 blocs), hauteur d'armature (1 à 4 : poutres fines et courbées),
## mâts et voiles (carrées ou triangulaires), beaupré, filets, nid-de-pie, canons, trappes en grille de fer,
## pièces de la cale (murs fins), hamacs (1 hamac = 1 matelot), coffres, cabine du capitaine (lit + table des
## cartes). La coque et le pont en planches sont posés automatiquement. Valeurs : data/naval.json.
## Un plan est un Dictionary simple (sauvegardé tel quel).

const KEYS := [
	"name",
	"preset",
	"role",
	"length",
	"height",
	"masts",
	"sails",
	"cannons",
	"hatches",
	"rooms",
	"hammocks",
	"chests",
	"bowsprit",
	"nets",
	"crows_nest"
]


static func cfg() -> Dictionary:
	return DataRegistry.get_table("naval")


static func presets() -> Array:
	return cfg().get("presets", [])


## Plan tiré d'un préréglage (frégate, galion, vaisseau de ligne, navire marchand…).
static func from_preset(id: String) -> Dictionary:
	for p: Dictionary in presets():
		if p["id"] == id:
			var d := {"preset": id}
			for k: String in KEYS:
				if p.has(k):
					d[k] = p[k]
			d["name"] = str(p["name"])
			return clamp_all(d)
	return clamp_all({"preset": "custom", "name": "Navire", "role": "war", "length": 12, "height": 2})


## Largeur selon la longueur (proportions d'un vrai navire).
static func width(d: Dictionary) -> int:
	if d.get("boat", false):
		return 2
	return clampi(roundi(int(d["length"]) * 0.28) + 1, 3, 9)


## Volume intérieur (pour les hamacs, coffres et points de vie).
static func volume(d: Dictionary) -> float:
	return int(d["length"]) * width(d) * int(d["height"]) * 0.6


static func gun_decks(d: Dictionary) -> int:
	return maxi(1, int(d["height"]) - 1)


## Maximum de chaque élément pour ce plan.
static func max_of(d: Dictionary, key: String) -> int:
	var lim: Dictionary = cfg().get("limits", {})
	var length := int(d.get("length", 10))
	match key:
		"length":
			return int(lim.get("length", [5, 30])[1])
		"height":
			return int(lim.get("height", [1, 4])[1])
		"masts":
			return clampi(1 + length / int(lim.get("masts_per_length", 9)), 1, 4)
		"cannons":
			var per_side := floori(maxi(0, length - 4) * float(lim.get("cannons_per_side_per_deck_per_length", 0.5)))
			return per_side * 2 * gun_decks(d)
		"hatches":
			return maxi(1, length / int(lim.get("hatch_per_length", 5)))
		"rooms":
			return maxi(0, length / int(lim.get("rooms_per_length", 6))) * int(d.get("height", 1))
		"hammocks":
			return maxi(2, floori(volume(d) * float(lim.get("hammocks_per_volume", 0.5))))
		"chests":
			return maxi(1, floori(volume(d) * float(lim.get("chests_per_volume", 0.35))))
	return 1


static func min_of(key: String) -> int:
	var lim: Dictionary = cfg().get("limits", {})
	match key:
		"length":
			return int(lim.get("length", [5, 30])[0])
		"height", "masts":
			return 1
	return 0


## Remet chaque valeur dans ses bornes (et complète les clés manquantes).
static func clamp_all(d: Dictionary) -> Dictionary:
	var def := {
		"name": "Navire",
		"preset": "custom",
		"role": "war",
		"length": 12,
		"height": 2,
		"masts": 1,
		"sails": "square",
		"cannons": 0,
		"hatches": 1,
		"rooms": 0,
		"hammocks": 4,
		"chests": 1,
		"bowsprit": true,
		"nets": true,
		"crows_nest": false
	}
	for k: String in def:
		if not d.has(k):
			d[k] = def[k]
	if d.get("boat", false):
		return d  # barque à rames : plan fixe (Rowboats)
	for k: String in ["length", "height", "masts", "cannons", "hatches", "rooms", "hammocks", "chests"]:
		d[k] = clampi(int(d[k]), min_of(k), max_of(d, k))
	d["cannons"] = int(d["cannons"]) / 2 * 2  # par paires (un de chaque bord)
	if d["sails"] not in ["square", "triangle"]:
		d["sails"] = "square"
	return d


## Équipage minimum : timonier, matelots selon les mâts, canonniers ; le capitaine dort dans sa cabine.
static func min_crew(d: Dictionary) -> int:
	var c: Dictionary = cfg().get("crew", {})
	var gunners := ceili(int(d["cannons"]) / float(c.get("cannons_per_gunner", 2)))
	return 1 + int(d["masts"]) * int(c.get("sailors_per_mast", 2)) + gunners


## Postes de l'équipage : [poste, nombre] (le capitaine en premier).
static func posts(d: Dictionary) -> Array:
	if d.get("boat", false):
		return [["rower", int(cfg().get("rowboat", {}).get("seats", 4))]]
	var c: Dictionary = cfg().get("crew", {})
	var out := [["captain", 1], ["helmsman", 1]]
	if d.get("crows_nest", false):
		out.append(["lookout", 1])
	out.append(["sailor", int(d["masts"]) * int(c.get("sailors_per_mast", 2))])
	var g := ceili(int(d["cannons"]) / float(c.get("cannons_per_gunner", 2)))
	if g > 0:
		out.append(["gunner", g])
	out.append(["cook", 1])
	return out


## Problèmes du plan (vide = valide).
static func problems(d: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if d.get("boat", false):
		return out
	if int(d["hammocks"]) < min_crew(d) - 1:
		out.append("Il manque des hamacs : %d marins au moins pour ce navire." % (min_crew(d) - 1))
	if d.get("crows_nest", false) and int(d["masts"]) < 1:
		out.append("Le nid-de-pie demande un mât.")
	return out


## Nom de la classe selon la taille, les ponts et les canons.
static func class_name_of(d: Dictionary) -> String:
	if d.get("boat", false):
		return "Barque à rames"
	var length := int(d["length"])
	var guns := int(d["cannons"])
	if d.get("role", "war") == "trade":
		return "Caboteur" if length < 15 else "Navire marchand"
	if length >= 27 and int(d["height"]) >= 3 and guns >= 24:
		return "Vaisseau de ligne (Man'O'War)"
	if length >= 22 and int(d["height"]) >= 3:
		return "Galion"
	if length >= 14:
		return "Frégate"
	return "Chaloupe armée" if guns > 0 else "Chaloupe"


## Nombre de chaque élément (liste montrée au joueur) : [clé, nom, nombre].
static func parts(d: Dictionary) -> Array:
	var length := int(d["length"])
	var w := width(d)
	var h := int(d["height"])
	var sails_per_mast := 2 if d["sails"] == "square" else 1
	return [
		["rib", "Poutres fines courbées (armature)", length * h],
		["keel_per_block", "Quille", length],
		["hull_plank_per_unit", "Planches de coque (auto)", ceili(length * (2.0 * h + w * 0.5))],
		["deck_plank_per_unit", "Planches de pont (auto)", ceili(length * w * 0.6 * h)],
		["mast", "Mâts", int(d["masts"])],
		[
			"sail_" + str(d["sails"]),
			"Voiles " + ("carrées" if d["sails"] == "square" else "triangulaires"),
			int(d["masts"]) * sails_per_mast
		],
		["bowsprit", "Proue et beaupré", 1 if d["bowsprit"] else 0],
		["nets", "Filets (haubans)", int(d["masts"]) if d["nets"] else 0],
		["crows_nest", "Nid-de-pie (vigie)", 1 if d["crows_nest"] else 0],
		["cannon", "Canons", int(d["cannons"])],
		["hatch", "Trappes en grille de fer", int(d["hatches"])],
		["room", "Pièces de la cale (murs fins)", int(d["rooms"])],
		["hammock", "Hamacs d'équipage", int(d["hammocks"])],
		["chest", "Coffres de cale", int(d["chests"])],
		["cabin", "Cabine du capitaine", 1],
		["captain_bed", "Lit du capitaine", 1],
		["chart_table", "Table des cartes", 1],
		["rudder", "Gouvernail", 1]
	]


## Coût total en ressources.
static func cost(d: Dictionary) -> Dictionary:
	var costs: Dictionary = cfg().get("costs", {})
	var acc := {}
	for p: Array in parts(d):
		var unit: Dictionary = costs.get(p[0], {})
		for k: String in unit:
			acc[k] = float(acc.get(k, 0.0)) + float(unit[k]) * int(p[2])
	var out := {}
	for k: String in acc:
		out[k] = ceili(float(acc[k]))
	return out


## Travail des charpentiers (secondes de travail cumulées).
static func work(d: Dictionary) -> float:
	var n := 0
	var c := cost(d)
	for k: String in c:
		n += int(c[k])
	return n * float(cfg().get("work_per_resource", 1.5))


static func max_hp(d: Dictionary) -> float:
	return volume(d) * float(cfg().get("combat", {}).get("hp_per_volume", 6))


static func cargo_capacity(d: Dictionary) -> int:
	return int(d["chests"]) * int(cfg().get("limits", {}).get("chest_capacity", 50))


# --- Géométrie (repère du navire : origine à la ligne de flottaison, l'avant vers -Z) ---


## Hauteur du pont au-dessus de l'eau.
static func deck_y(d: Dictionary) -> float:
	if d.get("boat", false):
		return 0.25
	return 0.35 + 0.5 * int(d["height"])


## Tirant d'eau (profondeur de la quille sous l'eau).
static func draft(d: Dictionary) -> float:
	return 0.35 + 0.3 * int(d["height"])


static func mast_height(d: Dictionary) -> float:
	return minf(18.0, 2.5 + 0.55 * int(d["length"]))


## Position (z) du i-ème mât, de l'avant vers l'arrière.
static func mast_z(d: Dictionary, i: int) -> float:
	var n := int(d["masts"])
	var length := float(d["length"])
	if n == 1:
		return -0.05 * length
	return lerpf(-0.3 * length, 0.18 * length, float(i) / float(n - 1))


## Demi-largeur de la coque à la position z (avant pointu, arrière plus carré).
static func half_width_at(d: Dictionary, z: float) -> float:
	var length := float(d["length"])
	var t := clampf(z / (length * 0.5), -1.0, 1.0)  # -1 = proue, +1 = poupe
	var w := float(width(d)) * 0.5
	if t < 0.0:
		return w * sqrt(maxf(0.0, 1.0 - pow(-t, 2.2)))  # proue effilée
	return w * (1.0 - 0.28 * pow(t, 3.0))  # poupe large (tableau arrière)


## Place d'un marin à bord selon son poste (repère du navire) ; k = rang dans le poste.
static func post_offset(d: Dictionary, post: String, k: int) -> Vector3:
	var length := float(d["length"])
	var dy := deck_y(d)
	if post == "rower":  # barque : deux bancs de deux
		return Vector3(0.35 if k % 2 == 0 else -0.35, dy, -0.6 + 1.0 * float(k / 2))
	match post:
		"captain":
			return Vector3(0.0, dy, 0.32 * length)
		"helmsman":
			return Vector3(0.0, dy, 0.42 * length - 0.3)
		"lookout":
			return Vector3(0.0, dy + mast_height(d) * 0.78, mast_z(d, 0))
		"gunner":
			var side := -1.0 if k % 2 == 0 else 1.0
			return Vector3(side * (half_width_at(d, 0.0) - 0.5), dy, lerpf(-0.25, 0.25, fmod(k * 0.37, 1.0)) * length)
		"cook":
			return Vector3(0.6, dy, -0.2 * length)
	var m := k % maxi(1, int(d["masts"]))
	return Vector3(0.7 if k % 2 == 0 else -0.7, dy, mast_z(d, m) + 0.8)
