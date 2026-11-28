class_name ShipCrew
extends RefCounted
## Équipage d'un navire (1.5) : comme une unité, chaque lutin reçoit un poste (capitaine, timonier, vigie,
## matelot, canonnier, cuisinier de bord). Le nombre de marins est limité par les hamacs (+ le capitaine, qui dort
## dans sa cabine). Les marins désignés rejoignent le navire quand il est à quai, puis vivent à bord : ils dorment
## dans leur hamac la nuit et mangent les vivres de la cale.

const POST_ORDER := ["captain", "helmsman", "lookout", "gunner", "sailor", "cook"]


static func post_name(post: String) -> String:
	return str(ShipDesign.cfg().get("crew", {}).get("posts", {}).get(post, post))


## Places de ce poste sur ce navire.
static func slots(sh: Dictionary, post: String) -> int:
	for p: Array in ShipDesign.posts(sh["design"]):
		if p[0] == post:
			return int(p[1])
	return 0


static func count(sh: Dictionary, post: String) -> int:
	var n := 0
	for k: int in sh["crew"]:
		if sh["crew"][k] == post:
			n += 1
	return n


## Marins possibles : un hamac chacun, plus le capitaine.
static func capacity(sh: Dictionary) -> int:
	return int(sh["design"]["hammocks"]) + 1  # barque : 3 + 1 = 4 places


## Donne un poste à un lutin (ou l'enlève avec post = ""). Renvoie un message d'erreur ou "".
static func assign(ships: Ships, sh: Dictionary, l: Lutin, post: String) -> String:
	if l == null:
		return "Lutin introuvable."
	if post == "":
		sh["crew"].erase(l.id)
		if l.ship_id == int(sh["id"]):
			disembark(ships, sh, l)
		return ""
	if not sh["crew"].has(l.id) and sh["crew"].size() >= capacity(sh):
		return "Plus de hamac libre : ajoutez des hamacs au plan du navire."
	if count(sh, post) >= slots(sh, post) and sh["crew"].get(l.id, "") != post:
		return "Tous les postes de %s sont pris." % post_name(post).to_lower()
	if l.ship_id >= 0 and l.ship_id != int(sh["id"]) and ships.ships.has(l.ship_id):
		disembark(ships, ships.ships[l.ship_id], l)  # il quitte d'abord le navire où il est
	for other: Dictionary in ships.ships.values():
		if other != sh:
			other["crew"].erase(l.id)
	if l.unit_id >= 0 and ships.sim.units != null:
		ships.sim.units._leave(l)
	sh["crew"][l.id] = post
	return ""


## Remplit les postes vides avec des lutins libres (bouton « Équipage automatique »).
static func auto_fill(ships: Ships, sh: Dictionary) -> int:
	var n := 0
	var taken := {}
	for o: Dictionary in ships.ships.values():
		for k: int in o["crew"]:
			taken[k] = true
	for post: String in POST_ORDER:
		for i in maxi(0, slots(sh, post) - count(sh, post)):
			for l: Lutin in ships.sim.colony.lutins:
				if taken.has(l.id) or not l.can_work() or l.unit_id >= 0 or l.jailed.y >= 0:
					continue
				if assign(ships, sh, l, post) == "":
					taken[l.id] = true
					n += 1
				break
	return n


static func aboard(ships: Ships, sh: Dictionary) -> Array[Lutin]:
	var out: Array[Lutin] = []
	for k: int in sh["crew"]:
		var l := ships.sim.colony.find_lutin(k)
		if l != null and l.ship_id == int(sh["id"]):
			out.append(l)
	return out


static func can_sail(ships: Ships, sh: Dictionary) -> bool:
	if sh["owner"] != "player":
		return true
	for l in aboard(ships, sh):
		if sh["crew"][l.id] in ["captain", "helmsman", "rower"]:
			return true
	return false


## Vitesse selon les matelots à bord (les pirates et marchands ont leur propre équipage).
static func crew_factor(ships: Ships, sh: Dictionary) -> float:
	if sh["owner"] != "player":
		return 1.0
	if Rowboats.is_boat(sh):
		return 1.0 if not aboard(ships, sh).is_empty() else 0.0  # il faut au moins un rameur
	var need := slots(sh, "sailor")
	if need <= 0:
		return 1.0
	var have := 0
	for l in aboard(ships, sh):
		if sh["crew"][l.id] == "sailor":
			have += 1
	var m := float(ShipDesign.cfg().get("sailing", {}).get("min_crew_speed_mult", 0.35))
	return m + (1.0 - m) * clampf(float(have) / need, 0.0, 1.0)


## Chaque seconde : les marins désignés rejoignent le navire à quai ; à bord, ils mangent les vivres.
static func tick_second(ships: Ships, sh: Dictionary) -> void:
	if sh["owner"] != "player":
		return
	var col := ships.sim.colony
	var r := float(ShipDesign.cfg().get("sailing", {}).get("board_radius", 3))
	var p: Vector3 = sh["pos"]
	for k: int in sh["crew"].keys():
		var l := col.find_lutin(k)
		if l == null:
			sh["crew"].erase(k)
			continue
		if l.ship_id == int(sh["id"]):
			_eat(sh, l)
			continue
		if l.ship_id >= 0:
			continue  # déjà dans une barque ou un autre navire
		if not sh.get("docked", false) or sh.get("shore_leave", false) or l.jailed.y >= 0 or not l.can_work():
			continue
		var shore := shore_near(ships, sh)
		var close := Vector2(l.pos.x - p.x, l.pos.z - p.z).length() <= r + float(ShipDesign.width(sh["design"])) * 0.5
		if close or (shore.y >= 0 and Vector3(l.cell).distance_to(Vector3(shore)) <= 1.5):  # au quai : il monte
			l.ship_id = int(sh["id"])
			l.order = {}
			l.path = []
			l.path_i = 0
			l.pending_path = false
			col.task_board.call("release", l)
			l.state = Lutin.State.IDLE
			continue
		if shore.y >= 0 and l.order.get("cell", Vector3i(-9, -9, -9)) != shore:
			LutinOrders.give(col, col.task_board, l, "move", shore, {"hold_s": 60.0})


## À bord : le marin suit le navire à son poste ; la nuit, il dort dans son hamac (sauf le timonier et la vigie).
static func crew_tick(ships: Ships, l: Lutin) -> void:
	var sh: Dictionary = ships.ships.get(l.ship_id, {})
	if sh.is_empty():  # navire disparu : le lutin regagne la terre
		l.ship_id = -1
		l.state = Lutin.State.IDLE
		var c := Vector2i(floori(l.pos.x), floori(l.pos.z))
		var land := Pathfinder.snap(ships.sim.world, Vector3i(c.x, ships.sim.world.surface_y(c.x, c.y), c.y))
		l.place_at(land if land.y >= 0 and ships.nav.water_y(c) < 0 else ships.sim.colony.stock.pos)
		return
	var post: String = sh["crew"].get(l.id, "sailor")
	var k := 0
	for o: int in sh["crew"]:
		if o == l.id:
			break
		if sh["crew"][o] == post:
			k += 1
	var off := ShipDesign.post_offset(sh["design"], post, k)
	var night := GameClock.is_night()
	if night and post not in ["helmsman", "lookout", "rower"]:
		off.y = ShipDesign.deck_y(sh["design"]) - 0.9  # dans la cale, au hamac
		l.state = Lutin.State.SLEEP
	elif l.state == Lutin.State.SLEEP:
		l.state = Lutin.State.IDLE
	var p: Vector3 = sh["pos"]
	l.pos = p + off.rotated(Vector3.UP, float(sh["yaw"])) - Vector3(0, 0.7, 0)
	l.cell = Vector3i(floori(l.pos.x), floori(l.pos.y), floori(l.pos.z))


static func _eat(sh: Dictionary, l: Lutin) -> void:
	if float(l.needs.get("hunger", 100.0)) > 50.0:
		return
	for food: String in sh["cargo"].keys():
		if int(sh["cargo"][food]) <= 0 or str(Stockpile._resource(food).get("category", "")) != "food":
			continue
		sh["cargo"][food] = int(sh["cargo"][food]) - 1
		if int(sh["cargo"][food]) <= 0:
			sh["cargo"].erase(food)
		l.needs["hunger"] = minf(100.0, float(l.needs["hunger"]) + float(Stockpile._resource(food).get("food", 45)))
		return


## Case de terre ferme la plus proche du navire (pour embarquer et débarquer).
static func shore_near(ships: Ships, sh: Dictionary) -> Vector3i:
	var p: Vector3 = sh["pos"]
	var c := Vector3i(floori(p.x), floori(p.y), floori(p.z))
	for r in range(1, 9):
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var q := Pathfinder.snap(ships.sim.world, c + Vector3i(dx, 0, dz), 4)
				if q.y >= 0:
					return q
	return Vector3i(-1, -1, -1)


static func disembark(ships: Ships, sh: Dictionary, l: Lutin) -> void:
	var shore := shore_near(ships, sh)
	l.ship_id = -1
	if Rowboats.is_boat(sh):
		sh["crew"].erase(l.id)  # descendu de la barque : sa place se libère
	l.state = Lutin.State.IDLE
	l.place_at(shore if shore.y >= 0 else ships.sim.colony.stock.pos)


## Tout l'équipage descend à terre (à quai, ou à la nage si le navire coule).
## Tout l'équipage descend : il reste à terre (permission) jusqu'à « Embarquer » ou un nouvel ordre.
static func disembark_all(ships: Ships, sh: Dictionary) -> void:
	sh["shore_leave"] = true
	for l in aboard(ships, sh):
		disembark(ships, sh, l)
