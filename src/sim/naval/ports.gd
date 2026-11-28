class_name Ports
extends RefCounted
## Ports (1.5) : des ports marchands existent sur les côtes (quai en pontons, capitainerie, marchand) ; un de
## vos navires qui y accoste peut vendre sa cargaison et acheter des marchandises. Construire une capitainerie au
## bord de l'eau fait de votre quai un port : des navires marchands y accostent régulièrement (le marchand passe
## alors par la mer, avec plus de marchandises). Valeurs : data/naval.json › ports.

const NAMES := ["Port-Salé", "Havre-Bleu", "Anse-aux-Mouettes", "Port-Ambre", "Baie-Dorée"]

var sim: GameSim
var npc: Array = []  # {"name", "cell": Vector3i (quai), "water": Vector2i}
var merchant_next_day: int = 0
var _port: Dictionary = {}
var _zone: HarborZone
var _port_tick: int = -1


func _init(s: GameSim) -> void:
	sim = s
	if s.structures != null:
		s.structures.changed.connect(invalidate)  # meuble posé / retiré : on revérifie la capitainerie


static func cfg() -> Dictionary:
	return ShipDesign.cfg().get("ports", {})


## Nouvelle partie : quelques ports marchands sur les côtes, loin du village.
func setup_new(start: Vector3i) -> void:
	npc.clear()
	merchant_next_day = int(cfg().get("merchant_every_days", 3))
	var ships: Ships = sim.ships
	var w := sim.world
	var want := int(cfg().get("npc_ports", 3))
	for i in 400:
		if npc.size() >= want:
			break
		var c := Vector2i(Rng.randi_range(8, w.size.x - 9), Rng.randi_range(8, w.size.z - 9))
		if Vector2(c.x - start.x, c.y - start.z).length() < 40.0:
			continue
		var land := Pathfinder.snap(w, Vector3i(c.x, w.surface_y(c.x, c.y), c.y), 2)
		if land.y < 0:
			continue
		var water := ships.nav.nearest_water(c, 4, 1)
		if water.x < 0 or npc.any(func(p: Dictionary) -> bool: return Vector2(p["water"] - water).length() < 40.0):
			continue
		_stamp(land, water)
		npc.append({"name": NAMES[npc.size() % NAMES.size()], "cell": land, "water": water})
	sim.world.bulk_version += 1  # quais posés en brut : les caches de navigation sur l'eau sont refaits


## Quai en pontons de la côte vers l'eau, capitainerie et étal du marchand.
func _stamp(land: Vector3i, water: Vector2i) -> void:
	var w := sim.world
	var pont := w.types.num("pontoon")
	var a := Vector2(land.x, land.z)
	var b := Vector2(water.x, water.y)
	var n := ceili(a.distance_to(b))
	for i in n + 1:
		var q := a.lerp(b, float(i) / maxf(1.0, n))
		var col := Vector2i(roundi(q.x), roundi(q.y))
		var wy := sim.ships.nav.water_y(col)
		if wy >= 0:
			w.set_raw(Vector3i(col.x, wy, col.y), pont)
			w.shapes[Vector3i(col.x, wy, col.y)] = ShapeMesh.Shape.SLAB_TOP * 4
	if sim.structures.footprint_free("harbor_office", land, 0):
		sim.structures.add("harbor_office", land, true, {"npc_port": true})


## Port joueur : une pièce « Capitainerie » (table des cartes + bureau du capitaine, 1.5.1) dans la zone portuaire ;
## renvoie le bureau du capitaine. Les capitaineries d'avant la 1.5.1 (bâtiment entier) comptent toujours.
## Recalculé au plus toutes les « port_check_ticks » (détection de pièce).
func player_port() -> Dictionary:
	if GameClock.tick_index - _port_tick < int(cfg().get("port_check_ticks", 50)) and _port_tick >= 0:
		if _port.is_empty() or sim.structures.items.has(int(_port.get("id", -1))):
			return _port
	_port_tick = GameClock.tick_index
	_port = _find_port()
	return _port


func _find_port() -> Dictionary:
	for s: Dictionary in sim.structures.built_with_tag("port"):
		if not s.get("npc_port", false):
			return s
	for s: Dictionary in sim.structures.built_with_tag("captain_desk"):
		if not zone().has_cell(s["cell"]):
			continue  # la capitainerie doit être dans la zone portuaire
		if RoomDetector.room_at(sim.world, sim.structures, s["cell"]).get("type", "") == "harbor_room":
			return s
	return {}


## Zone portuaire du joueur (créée au premier besoin : les navires et leur carte de l'eau existent alors).
func zone() -> HarborZone:
	if _zone == null:
		_zone = HarborZone.new(sim.world, sim.ships.nav)
	return _zone


## Le port est-il à revérifier tout de suite (meuble posé ou retiré) ?
func invalidate() -> void:
	_port_tick = -1


## Port (joueur ou marchand) près de ce navire : {"kind": "player"/"npc", "name", ...} ou {}.
func port_near(sh: Dictionary) -> Dictionary:
	var p: Vector3 = sh["pos"]
	var r := float(cfg().get("harbor_radius", 10))
	for port: Dictionary in npc:
		if Vector2(port["water"].x - p.x, port["water"].y - p.z).length() <= r:
			return {"kind": "npc", "name": port["name"]}
	var mine := player_port()
	if not mine.is_empty() and Vector2(mine["cell"].x - p.x, mine["cell"].z - p.z).length() <= r:
		return {"kind": "player", "name": "votre port"}
	return {}


## Vendre toute la cargaison au port marchand (prix un peu meilleurs qu'au marchand ambulant).
func sell_cargo(sh: Dictionary) -> String:
	if port_near(sh).get("kind", "") != "npc":
		return "Il faut accoster à un port marchand."
	var gold := 0
	var bonus := float(cfg().get("price_bonus_sell", 1.1))
	for k: String in sh["cargo"].keys():
		var unit := int(round(sim.trade.sell_price(k) * bonus))
		if unit <= 0:
			continue
		gold += unit * int(sh["cargo"][k])
		sh["cargo"].erase(k)
	sim.colony.stock.add("gold", gold)
	return "Cargaison vendue : %d or." % gold


## Acheter au port marchand : n objets mis dans la cale, payés en or.
func buy(sh: Dictionary, id: String, n: int) -> String:
	if port_near(sh).get("kind", "") != "npc":
		return "Il faut accoster à un port marchand."
	var unit := sim.trade.buy_price(id)
	n = mini(n, sim.colony.stock.count("gold") / maxi(1, unit))
	if n <= 0:
		return "Pas assez d'or."
	var left := sim.ships.add_cargo(sh, {id: n})
	var got := n - int(left.get(id, 0))
	sim.colony.stock.take("gold", got * unit)
	return "%d %s achetés." % [got, str(Stockpile._resource(id).get("name", id)).to_lower()]


## À votre port : la cargaison passe à la réserve du village (et les vivres de la réserve à bord sur demande).
func unload_to_stock(sh: Dictionary) -> String:
	if port_near(sh).get("kind", "") != "player" and not sh.get("docked", false):
		return "Accostez d'abord à votre port ou à un quai."
	var n := sim.ships.cargo_count(sh)
	for k: String in sh["cargo"]:
		sim.colony.stock.add(k, int(sh["cargo"][k]))
	sh["cargo"] = {}
	return "%d objets déchargés à la réserve." % n


## Charger des vivres de la réserve pour le voyage (jusqu'à la place libre).
func load_supplies(sh: Dictionary) -> String:
	var per_sailor := int(cfg().get("supplies_per_sailor", 6))
	var want := maxi(1, sh["crew"].size()) * per_sailor
	var moved := 0
	for food: String in sim.colony.stock.items.keys():
		if want <= 0 or str(Stockpile._resource(food).get("category", "")) != "food":
			continue
		var n := sim.colony.stock.take(food, want)
		var left := sim.ships.add_cargo(sh, {food: n})
		sim.colony.stock.add(food, int(left.get(food, 0)))
		moved += n - int(left.get(food, 0))
		want -= n
	return "%d vivres chargés à bord." % moved


## Chaque matin : un navire marchand vient à votre port (s'il y en a un).
func daily(day: int) -> void:
	var mine := player_port()
	if mine.is_empty() or day < merchant_next_day:
		return
	merchant_next_day = day + int(cfg().get("merchant_every_days", 3))
	var ships: Ships = sim.ships
	for s: Dictionary in ships.ships.values():
		if s["owner"] == "merchant":
			return
	var spot := Pirates.edge_water(ships, 6)
	var dock := ships.nav.nearest_water(Vector2i(mine["cell"].x, mine["cell"].z), 12, 2)
	if spot.x < 0 or dock.x < 0:
		return
	var d := ShipDesign.from_preset("merchant")
	d["name"] = "Marchand de " + NAMES[Rng.randi_range(0, NAMES.size() - 1)]
	var id := ships.add_ship(d, spot, "merchant")
	ships.ships[id]["npc_crew"] = int(cfg().get("merchant_crew", 8))
	ships.order(id, "dock", dock)
	EventBus.alert.emit("commerce", "Un navire marchand fait voile vers votre port.")


## Chaque seconde : un marchand à quai ouvre le commerce, puis repart.
func tick_second() -> void:
	var ships: Ships = sim.ships
	for sh: Dictionary in ships.ships.values().duplicate():
		if sh["owner"] != "merchant":
			continue
		if sh.get("docked", false) and not sh.get("traded", false):
			sh["traded"] = true
			sh["leave_at"] = (
				GameClock.tick_index + int(cfg().get("merchant_stay_s", 240)) * GameClock.ticks_per_second()
			)
			if not sim.trade.present:
				sim.trade._arrive(GameClock.day())
			EventBus.alert.emit("commerce", "%s est à quai : commerce ouvert (Gestion › Commerce)." % sh["name"])
		elif sh.get("traded", false) and GameClock.tick_index >= int(sh.get("leave_at", 0)):
			ships.remove_ship(int(sh["id"]))


func to_dict() -> Dictionary:
	var out := []
	for p: Dictionary in npc:
		out.append(
			{"name": p["name"], "cell": [p["cell"].x, p["cell"].y, p["cell"].z], "water": [p["water"].x, p["water"].y]}
		)
	return {"npc": out, "merchant_next_day": merchant_next_day, "harbor": zone().to_dict()}


func from_dict(d: Dictionary) -> void:
	npc.clear()
	for e: Dictionary in d.get("npc", []):
		var c: Array = e["cell"]
		var wv: Array = e["water"]
		npc.append(
			{
				"name": str(e["name"]),
				"cell": Vector3i(int(c[0]), int(c[1]), int(c[2])),
				"water": Vector2i(int(wv[0]), int(wv[1]))
			}
		)
	merchant_next_day = int(d.get("merchant_next_day", 3))
	zone().from_dict(d.get("harbor", []))
	invalidate()
