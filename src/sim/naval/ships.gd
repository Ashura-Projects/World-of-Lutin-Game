class_name Ships
extends RefCounted
## Navires (1.5) : construits au chantier naval d'après un plan (ShipDesign), puis mis à l'eau à côté du chantier.
## Un navire avance sur l'eau (WaterNav), reçoit des ordres (aller, attaquer, accoster, jeter l'ancre), porte un
## équipage (ShipCrew) et une cargaison (coffres), et se bat au canon (ShipCombat). Pirates et marchands sont
## aussi des navires (owner "pirate" / "merchant"). Sauvegardé avec la partie (clé « ships »).

signal ship_added(id: int)
signal ship_removed(id: int)
signal changed

static var active: Ships = null

var sim: GameSim
var ships: Dictionary = {}  # id -> navire
var next_id: int = 1
var nav: WaterNav
var fish: FishSchools  # bancs de poissons
var pirate_next_day: int = 0  # prochain navire pirate possible (Pirates.daily)
var shots: Array = []  # boulets en vol : {"from", "to", "t", "dur", "target", "dmg", "owner"}
var _searches: Dictionary = {}  # id navire -> WaterNav.Search (non sauvegardé)


func _init(s: GameSim) -> void:
	sim = s
	nav = WaterNav.new(s.world)
	fish = FishSchools.new(self)
	active = self


static func cfg() -> Dictionary:
	return ShipDesign.cfg()


## Commence un navire au chantier `shipyard_id` : ressources prises à la réserve, les charpentiers de marine
## le montent. instant (débug) : navire fini tout de suite, gratuit. Renvoie l'id ou un message d'erreur.
func start_build(shipyard_id: int, design: Dictionary, instant: bool = false) -> Variant:
	var yard: Dictionary = sim.structures.items.get(shipyard_id, {})
	if yard.is_empty() or not yard["built"]:
		return "Il faut un chantier naval construit."
	for p: Dictionary in ships.values():
		if p["state"] == "building" and int(p["shipyard"]) == shipyard_id:
			return "Ce chantier construit déjà un navire."
	var d := ShipDesign.clamp_all(design.duplicate(true))
	var bad := ShipDesign.problems(d)
	if not bad.is_empty():
		return bad[0]
	var yc: Vector3i = yard["cell"]
	var spot := nav.nearest_water(Vector2i(yc.x + 1, yc.z + 1), 12, margin_of(d))
	if spot.x < 0:
		return "Le chantier naval doit être au bord d'une eau assez large."
	var id := add_ship(d, spot, "player")
	var sh: Dictionary = ships[id]
	sh["shipyard"] = shipyard_id
	if instant:
		sh["state"] = "afloat"
		sh["progress"] = sh["work_total"]
		sh["paid"] = true
		EventBus.alert.emit("info", "%s est à quai, prêt à prendre la mer." % sh["name"])
	else:
		sh["state"] = "building"
		sh["paid"] = false
		_try_pay(sh)
		EventBus.alert.emit("info", "Chantier naval : %s est mis en chantier." % sh["name"])
	changed.emit()
	return id


## Ajoute un navire déjà à l'eau (débug, pirates, marchands, ou construction).
func add_ship(d: Dictionary, col: Vector2i, owner: String) -> int:
	var id := next_id
	next_id += 1
	var wy := nav.water_y(col)
	var sh := {
		"id": id,
		"name": str(d.get("name", "Navire")),
		"design": d,
		"owner": owner,
		"state": "afloat",
		"paid": true,
		"progress": 0.0,
		"work_total": ShipDesign.work(d),
		"shipyard": -1,
		"pos": Vector3(col.x + 0.5, float(maxi(wy, 0)) + 0.7, col.y + 0.5),
		"yaw": 0.0,
		"hp": ShipDesign.max_hp(d),
		"crew": {},
		"npc_crew": 0,
		"cargo": {},
		"order": {"kind": "anchor"},
		"path": [],
		"path_i": 0,
		"reload": 0.0,
		"docked": true,
		"parent": -1,
		"boats": Rowboats.carried(d)
	}
	ships[id] = sh
	ship_added.emit(id)
	return id


func remove_ship(id: int) -> void:
	if not ships.has(id):
		return
	ShipCrew.disembark_all(self, ships[id])
	ships.erase(id)
	_searches.erase(id)
	ship_removed.emit(id)
	changed.emit()


## Eau libre demandée autour du navire (en cases) : plus il est large, plus il faut de place.
static func margin_of(d: Dictionary) -> int:
	if d.get("boat", false):
		return 0
	return clampi(ShipDesign.width(d) / 2 - 1, 1, 3)


func col_of(sh: Dictionary) -> Vector2i:
	var p: Vector3 = sh["pos"]
	return Vector2i(floori(p.x), floori(p.z))


## Navire le plus proche d'une case (à `r` blocs au plus), ou {}.
func nearest(cell: Vector3i, r: float, owner: String = "player") -> Dictionary:
	var best := {}
	var bd := r
	for sh: Dictionary in ships.values():
		if sh["state"] != "afloat" or (owner != "" and sh["owner"] != owner):
			continue
		var p: Vector3 = sh["pos"]
		var d := Vector2(p.x - cell.x, p.z - cell.z).length()
		if d <= bd:
			bd = d
			best = sh
	return best


## Cargaison : ajoute ce qui tient dans les coffres, renvoie ce qui reste.
func add_cargo(sh: Dictionary, items: Dictionary) -> Dictionary:
	var room := ShipDesign.cargo_capacity(sh["design"]) - cargo_count(sh)
	var left := {}
	for k: String in items:
		var n := mini(room, int(items[k]))
		if n > 0:
			sh["cargo"][k] = int(sh["cargo"].get(k, 0)) + n
			room -= n
		if int(items[k]) - n > 0:
			left[k] = int(items[k]) - n
	return left


func cargo_count(sh: Dictionary) -> int:
	var n := 0
	for k: String in sh["cargo"]:
		n += int(sh["cargo"][k])
	return n


## Ordres : move (colonne d'eau), attack (navire cible), dock (accoster près d'un point), anchor (s'arrêter).
func order(id: int, kind: String, col: Vector2i = Vector2i(-1, -1), target: int = -1) -> String:
	var sh: Dictionary = ships.get(id, {})
	if sh.is_empty() or sh["state"] != "afloat":
		return "Ce navire n'est pas à l'eau."
	if sh["owner"] == "player" and kind != "anchor" and not ShipCrew.can_sail(self, sh):
		return "Il faut au moins un capitaine ou un timonier à bord (Équipage)."
	sh["order"] = {"kind": kind, "target": target}
	sh["path"] = []
	sh["path_i"] = 0
	sh["docked"] = false
	_searches.erase(id)
	match kind:
		"move", "dock":
			var dest := nav.nearest_water(col, 12, margin_of(sh["design"]))
			if dest.x < 0:
				sh["order"] = {"kind": "anchor"}
				return "Pas d'eau assez large par là."
			sh["order"]["to"] = dest
			_route(sh, dest)
		"join":
			var ship: Dictionary = ships.get(target, {})
			if ship.is_empty():
				sh["order"] = {"kind": "anchor"}
				return "Pas de navire à rejoindre."
			_route(sh, col_of(ship))
		"fish":
			var school := fish.near(col, 30.0)
			if school.is_empty():
				sh["order"] = {"kind": "anchor"}
				return "Pas de banc de poissons par là."
			var spot := nav.nearest_water(school["col"], 4, 0)
			sh["order"]["to"] = spot
			_route(sh, spot)
		"attack":
			var t: Dictionary = ships.get(target, {})
			if t.is_empty():
				sh["order"] = {"kind": "anchor"}
				return "Pas de navire à attaquer ici."
			sh["order"]["to"] = col_of(t)
			_route(sh, col_of(t))
		"anchor":
			sh["docked"] = true
	changed.emit()
	return ""


func _route(sh: Dictionary, dest: Vector2i) -> void:
	var m := mini(margin_of(sh["design"]), _room(col_of(sh)))  # une barque passe partout où il y a de l'eau
	_searches[sh["id"]] = WaterNav.Search.new(nav, col_of(sh), dest, m, 6000)


## Place libre réelle autour d'une colonne (pour ne pas bloquer un navire déjà serré contre la côte).
func _room(c: Vector2i) -> int:
	for m in range(3, 0, -1):
		if nav.fits(c, m):
			return m
	return 0


## Vitesse en blocs par seconde : mâts, taille, équipage à bord.
func speed_of(sh: Dictionary) -> float:
	var s: Dictionary = cfg().get("sailing", {})
	var d: Dictionary = sh["design"]
	if d.get("boat", false):
		return float(Rowboats.cfg().get("speed", 1.8)) * ShipCrew.crew_factor(self, sh)
	var v := float(s.get("base_speed", 1.6)) + float(s.get("per_mast", 0.35)) * int(d["masts"])
	v -= float(s.get("size_drag", 0.02)) * int(d["length"])
	return maxf(0.4, v) * ShipCrew.crew_factor(self, sh)


## Chaque tick : recherches de route, déplacement et cap, boulets en vol.
func tick() -> void:
	var budget := int(cfg().get("sailing", {}).get("route_nodes_per_tick", 60))
	for id: int in _searches.keys():
		if budget <= 0:
			break
		var se: WaterNav.Search = _searches[id]
		budget -= se.step(budget)
		if not se.done:
			continue
		_searches.erase(id)
		var sh: Dictionary = ships.get(id, {})
		if sh.is_empty():
			continue
		if se.ok:
			sh["path"] = se.path
			sh["path_i"] = 1
		else:
			sh["order"] = {"kind": "anchor"}
			if sh["owner"] == "player":
				EventBus.alert.emit("alerte", "%s ne trouve pas de route sur l'eau." % sh["name"])
	var dt := 1.0 / GameClock.ticks_per_second()
	for sh: Dictionary in ships.values():
		if sh["state"] == "afloat":
			_sail(sh, dt)
	ShipCombat.tick_shots(self, dt)


func _sail(sh: Dictionary, dt: float) -> void:
	var path: Array = sh["path"]
	var i := int(sh["path_i"])
	if i >= path.size() or path.is_empty():
		if not path.is_empty():
			_arrived(sh)
		return
	var tgt: Vector2i = path[i]
	var p: Vector3 = sh["pos"]
	var to := Vector2(tgt.x + 0.5 - p.x, tgt.y + 0.5 - p.z)
	var want := atan2(-to.x, -to.y)
	var turn := float(cfg().get("sailing", {}).get("turn_rate", 0.9)) * dt
	sh["yaw"] = float(sh["yaw"]) + clampf(wrapf(want - float(sh["yaw"]), -PI, PI), -turn, turn)
	var step := speed_of(sh) * dt
	if to.length() <= step:
		p.x = tgt.x + 0.5
		p.z = tgt.y + 0.5
		sh["path_i"] = i + 1
	else:
		var d := to.normalized() * step
		p.x += d.x
		p.z += d.y
	var wy := nav.water_y(Vector2i(floori(p.x), floori(p.z)))
	if wy >= 0:
		p.y = float(wy) + 0.7
	sh["pos"] = p


func _arrived(sh: Dictionary) -> void:
	sh["path"] = []
	sh["path_i"] = 0
	var o: Dictionary = sh["order"]
	if o.get("kind", "") == "dock":
		sh["docked"] = true
		sh["order"] = {"kind": "anchor"}
		if sh["owner"] == "player":
			EventBus.alert.emit("info", "%s a accosté." % sh["name"])
	elif o.get("kind", "") == "move":
		sh["order"] = {"kind": "anchor"}
		sh["docked"] = true


## Chaque seconde : paiement et travail des chantiers, poursuite des cibles, tirs, équipage qui embarque.
func tick_second() -> void:
	for sh: Dictionary in ships.values():
		if sh["state"] == "building":
			_build_tick(sh)
		elif sh["state"] == "afloat":
			if Rowboats.is_boat(sh):
				Rowboats.tick_second(self, sh)
			else:
				ShipCombat.tick_second(self, sh)
			ShipCrew.tick_second(self, sh)


func _try_pay(sh: Dictionary) -> bool:
	if sh["paid"]:
		return true
	var c := ShipDesign.cost(sh["design"])
	var st := sim.colony.stock
	for k: String in c:
		if st.count(k) < int(c[k]):
			return false
	for k: String in c:
		st.take(k, int(c[k]))
	sh["paid"] = true
	return true


## Chantier : une fois les matériaux réunis, chaque charpentier de marine affecté reçoit une tâche de travail.
func _build_tick(sh: Dictionary) -> void:
	if not _try_pay(sh):
		return
	var yard: Dictionary = sim.structures.items.get(int(sh["shipyard"]), {})
	if yard.is_empty():
		return
	var staff: Array = sim.production.staff.get(int(yard["id"]), [])
	var open := 0
	for t: Dictionary in sim.board.tasks.values():
		if t["kind"] == "craft" and int(t.get("struct_id", -1)) == int(yard["id"]):
			open += 1
	var spots := [Vector3i(0, 0, 0), Vector3i(2, 0, 0), Vector3i(0, 0, 2), Vector3i(2, 0, 2)]
	for i in range(open, mini(staff.size(), spots.size())):
		var cell: Vector3i = Pathfinder.snap(sim.world, yard["cell"] + spots[i])
		if cell.y < 0 or sim.board._by_cell.has(cell):
			continue
		var tid := sim.board._new_task(
			"craft", cell, "shipwright", 10.0, {"recipe": "ship_work", "struct_id": yard["id"], "order": {"done": 0}}
		)
		if tid >= 0:
			sim.board.tasks[tid]["assigned"] = [staff[i]]


## Fin d'une tâche de travail au chantier (appelé par BuildExec).
func work_done(yard_id: int, amount: float, l: Lutin) -> void:
	for sh: Dictionary in ships.values():
		if sh["state"] != "building" or int(sh["shipyard"]) != yard_id:
			continue
		sh["progress"] = float(sh["progress"]) + amount * (1.0 + 0.05 * l.job_level("shipwright"))
		if float(sh["progress"]) >= float(sh["work_total"]):
			sh["progress"] = sh["work_total"]
			sh["state"] = "afloat"
			EventBus.alert.emit("info", "%s est à l'eau ! Donnez-lui un équipage (touchez le navire)." % sh["name"])
			EventBus.sfx.emit("fanfare", Vector3(sh["pos"]))
		changed.emit()
		return


## Débug : finir tout de suite le navire en chantier.
func finish_now(id: int) -> void:
	var sh: Dictionary = ships.get(id, {})
	if sh.is_empty() or sh["state"] != "building":
		return
	sh["paid"] = true
	sh["progress"] = sh["work_total"]
	sh["state"] = "afloat"
	changed.emit()


func to_dict() -> Dictionary:
	var out := []
	for sh: Dictionary in ships.values():
		var e := sh.duplicate(true)
		var p: Vector3 = sh["pos"]
		e["pos"] = [p.x, p.y, p.z]
		e["path"] = []
		e["path_i"] = 0
		var crew := {}
		for k: Variant in sh["crew"]:
			crew[str(k)] = sh["crew"][k]
		e["crew"] = crew
		var o: Dictionary = sh["order"].duplicate()
		if o.has("to"):
			o["to"] = [o["to"].x, o["to"].y]
		e["order"] = o
		out.append(e)
	return {"ships": out, "next_id": next_id, "pirate_next_day": pirate_next_day, "fish": fish.to_dict()}


func from_dict(d: Dictionary) -> void:
	for id: int in ships.keys():
		ship_removed.emit(id)
	ships.clear()
	_searches.clear()
	shots.clear()
	for e: Dictionary in d.get("ships", []):
		var sh := e.duplicate(true)
		sh["id"] = int(e["id"])
		var p: Array = e["pos"]
		sh["pos"] = Vector3(float(p[0]), float(p[1]), float(p[2]))
		sh["design"] = ShipDesign.clamp_all(e["design"])
		var crew := {}
		for k: String in e.get("crew", {}):
			crew[int(k)] = str(e["crew"][k])
		sh["crew"] = crew
		var cargo := {}
		for k: String in e.get("cargo", {}):
			cargo[k] = int(e["cargo"][k])
		sh["cargo"] = cargo
		var o: Dictionary = e.get("order", {"kind": "anchor"})
		if o.has("to"):
			o["to"] = Vector2i(int(o["to"][0]), int(o["to"][1]))
		if o.get("kind", "") in ["move", "dock", "attack", "fish"]:
			o = {"kind": "anchor"}  # la route sera redemandée
		sh["order"] = o
		for k: String in ["shipyard", "npc_crew", "parent"]:
			sh[k] = int(e.get(k, 0 if k == "npc_crew" else -1))
		sh["boats"] = int(e.get("boats", Rowboats.carried(sh["design"])))
		ships[sh["id"]] = sh
		ship_added.emit(sh["id"])
	next_id = int(d.get("next_id", ships.size() + 1))
	pirate_next_day = int(d.get("pirate_next_day", 0))
	fish.from_dict(d.get("fish", {}))
	active = self
