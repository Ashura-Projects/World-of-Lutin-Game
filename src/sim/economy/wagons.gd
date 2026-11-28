class_name Wagons
extends RefCounted
## Chariots (1.5) : un chariot de bois sur quatre roues transporte des ressources. On le charge à la réserve,
## deux lutins le poussent (ou un cheval le tire, plus vite) jusqu'à l'endroit voulu, puis on le décharge :
## dans le coffre d'un camp de campagne tout proche, dans la cale d'un bateau à quai, sinon à la réserve.
## Valeurs : data/military.json › wagon. Cargaison : structure["cargo"] (sauvegardée avec les objets).

const GROUPS := {
	"food": "Nourriture",
	"wood": "Bois",
	"stone": "Pierre",
	"metal": "Métal",
	"weapons": "Armes",
	"all": "Un peu de tout"
}


static func cfg() -> Dictionary:
	return DataRegistry.get_table("military").get("wagon", {})


static func load_of(s: Dictionary) -> int:
	var n := 0
	var cargo: Dictionary = s.get("cargo", {})
	for k: String in cargo:
		n += int(cargo[k])
	return n


static func capacity() -> int:
	return int(cfg().get("capacity", 120))


## Ressources d'un groupe (catégories de data/resources.json et listes de data/military.json › wagon.groups).
static func in_group(res: String, group: String) -> bool:
	if group == "all":
		return true
	var cat := str(Stockpile._resource(res).get("category", ""))
	var lists: Dictionary = cfg().get("groups", {})
	return cat == group or Array(lists.get(group, [])).has(res)


## Charge le chariot depuis la réserve (jusqu'à sa capacité). Renvoie le message pour le joueur.
static func load_from_stock(stock: Stockpile, s: Dictionary, group: String) -> String:
	var room := capacity() - load_of(s)
	if room <= 0:
		return "Le chariot est plein."
	var cargo: Dictionary = s.get_or_add("cargo", {})
	var keys: Array = stock.items.keys()
	keys.sort()
	var moved := 0
	for k: String in keys:
		if room <= 0:
			break
		if not in_group(k, group) or k == "gold":
			continue
		var n := stock.take(k, mini(room, int(stock.items.get(k, 0))))
		if n > 0:
			cargo[k] = int(cargo.get(k, 0)) + n
			room -= n
			moved += n
	if moved == 0:
		return "Rien à charger (%s)." % str(GROUPS.get(group, group)).to_lower()
	return "%d objets chargés (%d / %d)." % [moved, load_of(s), capacity()]


## Décharge : coffre d'un camp proche, cale d'un bateau proche, sinon la réserve du village.
static func unload(sim: GameSim, s: Dictionary) -> String:
	var cargo: Dictionary = s.get("cargo", {})
	if cargo.is_empty():
		return "Le chariot est vide."
	var r := float(cfg().get("unload_radius", 6))
	var n := load_of(s)
	for u: Dictionary in sim.units.units.values():
		var fc: Dictionary = u.get("fcamp", {})
		if not fc.is_empty() and Vector3(fc["center"]).distance_to(Vector3(s["cell"])) <= r + 6.0:
			for k: String in cargo:
				fc["chest"][k] = int(fc["chest"].get(k, 0)) + int(cargo[k])
			s["cargo"] = {}
			return "%d objets déposés dans le coffre du camp de %s." % [n, u["name"]]
	if sim.ships != null:
		var ship := sim.ships.nearest(s["cell"], r + 4.0)
		if not ship.is_empty():
			s["cargo"] = sim.ships.add_cargo(ship, cargo)
			return "%d objets chargés dans la cale de %s." % [n - load_of(s), ship["name"]]
	for k: String in cargo:
		sim.colony.stock.add(k, int(cargo[k]))
	s["cargo"] = {}
	return "%d objets rangés à la réserve." % n


## Déplacer : un cheval attelé le tire seul (plus vite), sinon deux lutins libres le poussent.
static func move(sim: GameSim, s: Dictionary, dest: Vector3i) -> String:
	var n := int(cfg().get("pushers", 2))
	var free := sim.colony.lutins.filter(
		func(l: Lutin) -> bool: return l.can_work() and not l.mobilized and l.jailed.y < 0 and l.order.is_empty()
	)
	free.sort_custom(
		func(a: Lutin, b: Lutin) -> bool:
			return Vector3(a.cell).distance_to(Vector3(s["cell"])) < Vector3(b.cell).distance_to(Vector3(s["cell"]))
	)
	var riders := free.filter(func(l: Lutin) -> bool: return l.horse >= 0)
	if not riders.is_empty():
		LutinOrders.give(sim.colony, sim.board, riders[0], "push", dest, {"struct": s["id"], "lead": true})
		return "%s attelle son cheval au chariot." % riders[0].name
	if free.size() < n:
		return "Il faut %d lutins libres pour pousser le chariot." % n
	for i in n:
		LutinOrders.give(sim.colony, sim.board, free[i], "push", dest, {"struct": s["id"], "lead": i == 0})
	return "%s et %s poussent le chariot." % [free[0].name, free[1].name]
