class_name Colony
extends RefCounted
## Les lutins du village : apparition, besoins, décisions (manger, dormir, flâner, travailler), déplacements.
## Logique pure (sans nœud) : un appel à tick() = un tick de simulation.

signal lutin_added(l: Lutin)
signal lutin_removed(id: int)
signal cart_moved(pos: Vector3i)

var world: VoxelWorld
var lutins: Array[Lutin] = []
var stock := Stockpile.new()
var next_id: int = 1
var stores: StoreZones  # zones de réserve définies par le joueur (dépôt et retrait, avec filtres)
var task_board: RefCounted = null  # TaskBoard (J4) : fournit des tâches aux lutins libres
var structures: Structures = null  # sources de chaleur (J6)
var heating_ok: bool = true  # faux si le bois de chauffage manque
var combat: RefCounted = null  # Combat (J7) : mobilisation, cachette
var education: RefCounted = null  # Education (J8) : école des enfants
var fauna_ref: Fauna = null  # chevaux montés (1.3)
var cart_yaw: float = 0.0  # orientation de la charrette (sens de la dernière marche)
var cemetery: Array[Vector3i] = []  # zone de cimetière : les morts y sont enterrés (pierre tombale)
var _pop: Dictionary
var _move: Dictionary
var _needs: Dictionary
var prof_search: int = 0  # mesure (outil de bench)
var _walk_mult: Dictionary = {}  # métier -> multiplicateur de marche (cache)
var _searches: Dictionary = {}  # id lutin -> PathSearch en cours


func _init(w: VoxelWorld) -> void:
	world = w
	stores = StoreZones.new(w)
	_pop = DataRegistry.get_table("population")
	_move = _pop.get("movement", {})
	_needs = _pop.get("needs", {})


## Nouvelle partie : n lutins adultes autour du chariot, chariot rempli selon data/start.json.
func spawn_start(center: Vector3i, n: int) -> void:
	stock.pos = Pathfinder.snap(world, center)
	var cart: Dictionary = DataRegistry.get_table("start").get("cart", {})
	var sm := GameRules.get_mult("start_mult")  # difficulté : chariot plus ou moins rempli
	for k: String in cart.get("fixed", {}):
		stock.add(k, maxi(1, roundi(int(cart["fixed"][k]) * sm)))
	for k: String in cart.get("per_lutin", {}):
		stock.add(k, maxi(1, roundi(int(cart["per_lutin"][k]) * n * sm)))
	var names: Array = DataRegistry.get_table("names").get("names", ["Lutin"])
	var ages: Array = _pop.get("ages", [])
	var adult_from := 60
	for a: Dictionary in ages:
		if a["id"] == "adult":
			adult_from = int(a["from_day"])
	for i in n:
		var l := Lutin.new()
		l.id = next_id
		next_id += 1
		l.name = unique_name(names)
		l.sex = "f" if i % 2 == 0 else "m"
		l.age_days = adult_from + Rng.randi_range(0, 120)
		l.hp = float(_pop.get("combat", {}).get("hp", 50))
		for apt: String in l.aptitudes:
			l.aptitudes[apt] = Rng.randi_range(10, 40)
		l.set_job("hauler")
		var spot := Pathfinder.snap(world, stock.pos + Vector3i(i % 3 - 1, 0, i / 3 - 1))
		l.place_at(spot if spot.y >= 0 else stock.pos)
		lutins.append(l)
		lutin_added.emit(l)


## Un prénom pas encore porté au village (si possible).
func unique_name(names: Array) -> String:
	var used := lutins.map(func(x: Lutin) -> String: return x.name)
	var free := names.filter(func(n: String) -> bool: return not used.has(n))
	var pool: Array = free if not free.is_empty() else names
	return str(pool[Rng.randi_range(0, pool.size() - 1)])


func tick() -> void:
	var tpd := float(GameClock.ticks_per_day())
	var night := GameClock.is_night()
	var t0 := Time.get_ticks_usec()
	_run_searches()
	prof_search += Time.get_ticks_usec() - t0
	var tps := GameClock.ticks_per_second()
	var seasons: Array = DataRegistry.get_table("time").get("seasons", [])
	var winter: bool = not seasons.is_empty() and seasons[GameClock.season_index()]["id"] == "winter"
	for l in lutins:
		# 1.5 : besoins mis à jour une fois par seconde (étalé selon le lutin), même total qu'à chaque tick
		if (GameClock.tick_index + l.id) % tps == 0:
			_update_needs(l, tpd / tps, winter)
		if l.ship_id >= 0 and Ships.active != null:
			ShipCrew.crew_tick(Ships.active, l)  # 1.5 : à bord, il suit le navire
			continue
		# gravité : seulement si le lutin a changé de case ou si un bloc a changé
		if l.grav_ver != world.edit_version or l.grav_cell != l.cell:
			if LutinGravity.fall(self, l):
				continue  # tombe : plus de sol sous les pieds
			l.grav_ver = world.edit_version
			l.grav_cell = l.cell
		if l.pending_path and not l.mobilized:
			continue  # attend son chemin
		_decide(l, night)
		_act(l)


## Fait avancer les recherches de chemin avec un budget fixe de nœuds par tick.
func _run_searches() -> void:
	var budget := int(_move.get("path_nodes_per_tick", 250))
	for id: int in _searches.keys():
		if budget <= 0:
			break
		var s: PathSearch = _searches[id]
		budget -= s.step(budget)
		if s.status == PathSearch.Status.RUNNING:
			continue
		_searches.erase(id)
		var l := find_lutin(id)
		if l == null:
			continue
		l.pending_path = false
		if s.status == PathSearch.Status.FAILED:
			l.state = Lutin.State.IDLE
			# 1.5 : petite pause avant de réessayer (un lutin coincé ne relance pas une recherche à chaque tick)
			l.wait_ticks = maxi(l.wait_ticks, int(_move.get("path_fail_wait_s", 3)) * GameClock.ticks_per_second())
			if task_board != null:
				task_board.call("path_failed", l)
			continue
		l.set_path(s.path)
		if not l.has_path():  # déjà sur place
			l.state = Lutin.State.IDLE
			if task_board != null:
				task_board.call("arrived", l)


func _update_needs(l: Lutin, tpd: float, winter: bool) -> void:
	if GameRules.active != null and GameRules.active.god_mode:
		for k: String in l.needs:
			l.needs[k] = maxf(float(l.needs[k]), 90.0)  # mode dieu (débug) : jamais faim, froid ni fatigue
		return
	var food_mult: float = Realm.active.food_mult() if Realm.active != null else 1.0
	if Religion.active != null and l.faith >= 50.0:
		food_mult *= Religion.active.food_mult()  # dogme « Ascèse »
	l.needs["hunger"] = maxf(0.0, l.needs["hunger"] - float(_needs["hunger"]["loss_per_day"]) * food_mult / tpd)
	if l.state == Lutin.State.SLEEP:
		l.needs["sleep"] = minf(100.0, l.needs["sleep"] + float(_needs["sleep"]["recover_per_day"]) / tpd)
	else:
		l.needs["sleep"] = maxf(0.0, l.needs["sleep"] - float(_needs["sleep"]["loss_per_day"]) / tpd)
	# l'hiver, on a froid loin d'un feu (ou si le bois manque)
	var wcfg: Dictionary = _needs.get("warmth", {})
	var warm := (
		winter
		and structures != null
		and heating_ok
		and structures.warmth_near(l.cell, float(wcfg.get("heated_radius", 5))) > 0.0
	)
	if warm or not winter:
		l.needs["warmth"] = minf(100.0, l.needs["warmth"] + float(wcfg.get("recover_near_fire_per_day", 200)) / tpd)
	else:
		l.needs["warmth"] = maxf(0.0, l.needs["warmth"] - float(wcfg.get("loss_per_day_winter", 60)) / tpd)


func _decide(l: Lutin, night: bool) -> void:
	if l.jailed.y >= 0:
		_decide_jailed(l)
		return
	if _decide_alert(l):
		return
	if LutinOrders.tick(self, l):
		return
	_decide_normal(l, night)


## Prisonnier : reste dans sa cage (on l'y conduit s'il n'y est pas).
func _decide_jailed(l: Lutin) -> void:
	if l.state == Lutin.State.WALK and (l.has_path() or l.pending_path):
		return
	if l.cell != l.jailed and Pathfinder.walkable(world, l.jailed):
		l.place_at(l.jailed)
	l.state = Lutin.State.SLEEP if GameClock.is_night() else Lutin.State.IDLE


## Charrette déplacée (ordre « Déplacer la charrette ») : la réserve principale change de place.
func move_cart(cell: Vector3i) -> void:
	var c := Pathfinder.snap(world, cell)
	if c.y < 0:
		return
	stock.pos = c
	cart_moved.emit(c)
	EventBus.alert.emit("info", "La charrette a été déplacée.")


## Cloche : mobilisé (Combat le dirige) ou à l'abri. Renvoie true si la cloche décide.
func _decide_alert(l: Lutin) -> bool:
	if l.mobilized:
		return true
	if not l.hiding:
		return false
	if l.state == Lutin.State.WALK and l.has_path():
		return true
	var shelter := l.home if l.home.y >= 0 else stock.pos
	if not _near(l.cell, shelter, 1):
		_go(l, shelter, "abri", true)
	else:
		l.state = Lutin.State.SLEEP
	return true


func _decide_normal(l: Lutin, night: bool) -> void:
	if l.state == Lutin.State.WORK and not l.can_work():
		if l.wait_ticks > 0:
			return
		l.state = Lutin.State.IDLE
	if l.state == Lutin.State.WORK:
		var urgent: bool = l.needs["hunger"] < float(_needs["hunger"]["critical"]) * 2.0 or l.needs["sleep"] < 15.0
		if not urgent:
			return
		if task_board != null:
			task_board.call("release", l)
	if l.state == Lutin.State.SLEEP:
		if l.needs["sleep"] >= float(_needs["sleep"]["wake_above"]) and not night:
			l.state = Lutin.State.IDLE
		return
	if l.state == Lutin.State.EAT or l.wait_ticks > 0:
		return
	if l.state == Lutin.State.WALK and l.has_path():
		return
	if l.needs["hunger"] < float(_needs["hunger"]["eat_below"]) and stock.food_total() > 0:
		if at_store(l.cell, "food"):
			l.needs["hunger"] = minf(100.0, l.needs["hunger"] + stock.take_best_food())
			l.state = Lutin.State.EAT
			l.wait_ticks = int(float(_needs.get("eat_duration_s", 3)) * GameClock.ticks_per_second())
		else:
			_go(l, store_near(l.cell, "food"), "manger", true)
		return
	var curfew: bool = Realm.active != null and Realm.active.law_on("curfew")
	if l.needs["sleep"] < float(_needs["sleep"]["go_to_bed_below"]) or (night and (l.needs["sleep"] < 90.0 or curfew)):
		if l.home.y >= 0 and not _near(l.cell, l.home, 1):
			_go(l, l.home, "dormir", true)
		else:
			if l.home.y >= 0 and l.cell != l.home and Pathfinder.walkable(world, l.home):
				l.place_at(l.home)  # 1.6.1 : à côté du lit, il se couche dedans
			l.state = Lutin.State.SLEEP
		return
	if not l.can_work():
		_child_day(l)
		return
	if task_board != null and task_board.call("assign", l):
		return
	if (Realm.active != null and Realm.active.soldier_idle(l)) or Leisure.try(self, l):
		return
	# flâner autour du camp
	l.state = Lutin.State.IDLE
	_stroll(l, stock.pos, int(_move.get("wander_radius", 10)), "flâner")
	var w: Array = _move.get("idle_wait_s", [2, 6])
	l.wait_ticks = Rng.randi_range(int(w[0]), int(w[1])) * GameClock.ticks_per_second()


func _job_walk_mult(job: String) -> float:
	if not _walk_mult.has(job):
		_walk_mult[job] = float(DataRegistry.find("jobs", "jobs", job).get("walk_mult", 1.0))
	return _walk_mult[job]


func _act(l: Lutin) -> void:
	if l.wait_ticks > 0:
		l.wait_ticks -= 1
		if l.wait_ticks == 0 and l.state == Lutin.State.EAT:
			l.state = Lutin.State.IDLE
	if l.state == Lutin.State.WORK and task_board != null and l.can_work():
		task_board.call("work", l)
	if l.state == Lutin.State.WALK:
		if task_board != null and l.task_id >= 0:
			task_board.call("while_walking", l)
		var speed := float(_move.get("walk_speed", 2.2)) * world.types.speed[world.get_block(l.cell + Vector3i.DOWN)]
		speed *= _job_walk_mult(l.job)  # éclaireurs plus rapides
		speed *= Horses.speed_mult(l)  # à cheval
		speed *= Soldiering.move_mult(l)  # agilité (entraînement)
		if l.state == Lutin.State.WALK and l.walk(speed / GameClock.ticks_per_second()):
			l.state = Lutin.State.IDLE
			if task_board != null:
				task_board.call("arrived", l)


## Les enfants vont à l'école le jour (s'il y en a une), sinon jouent près de la maison ;
## les bébés restent près de la maison.
func _child_day(l: Lutin) -> void:
	var school: Vector3i = education.call("school_cell") if education != null else Vector3i(-1, -1, -1)
	if l.age_stage() == "child" and school.y >= 0:
		if _near(l.cell, school, 2):
			l.state = Lutin.State.WORK  # en classe
			l.wait_ticks = 5 * GameClock.ticks_per_second()
		else:
			_go(l, school, "école", true)
		return
	var base := l.home if l.home.y >= 0 else stock.pos
	_stroll(l, base, 3 if l.age_stage() == "baby" else 6, "jouer")
	l.wait_ticks = Rng.randi_range(3, 8) * GameClock.ticks_per_second()


## Balade (1.5) : près du centre, quelques pas au hasard sur les cases voisines (aucune recherche de chemin) ;
## trop loin, on revient vers le centre.
func _stroll(l: Lutin, center: Vector3i, r: int, why: String) -> void:
	var d := Vector2i(l.cell.x - center.x, l.cell.z - center.z)
	if maxi(absi(d.x), absi(d.y)) > r + 2:
		var target := Pathfinder.snap(world, center + Vector3i(Rng.randi_range(-r, r), 0, Rng.randi_range(-r, r)))
		if target.y >= 0:
			_go(l, target, why)
		return
	var path := Pathfinder.stroll(world, l.cell, Vector3i(-1, -1, -1), Rng.randi_range(3, maxi(4, r)))
	l.set_path(path)


## Demande un chemin (budget limité par tick). Renvoie false si le chemin est impossible.
## Les balades (flâner, jouer) ont un petit budget : un but inaccessible ne coûte presque rien (1.5).
func _go(l: Lutin, target: Vector3i, why: String, near: bool = false, reach_up: int = 1) -> bool:
	var cap := int(_move.get("path_max_nodes", 3000))
	if why in ["flâner", "jouer"]:
		cap = int(_move.get("wander_max_nodes", 300))
	_searches[l.id] = PathSearch.new(world, l.cell, target, cap, near, reach_up)
	l.pending_path = true
	l.path = []
	l.path_i = 0
	l.state = Lutin.State.WALK
	return true


## Pour les tâches (J4) : envoyer un lutin vers une case ; near = s'arrêter à côté.
func send(l: Lutin, target: Vector3i, near: bool = false, reach_up: int = 1) -> bool:
	return _go(l, target, "tâche", near, reach_up)


static func _near(a: Vector3i, b: Vector3i, r: int) -> bool:
	var d := (a - b).abs()
	return d.x <= r and d.z <= r and d.y <= 1


## Changer de métier : l'outil du nouveau métier est pris dans la réserve, l'ancien y retourne.
## Renvoie false s'il n'y a pas l'outil en réserve.
func change_job(l: Lutin, job: String) -> bool:
	if job == l.job:
		return true
	var jd := DataRegistry.find("jobs", "jobs", job)
	if jd.has("requires_training") and not l.trained.has(str(jd["requires_training"])) and not l.trained.has(job):
		return false  # métier spécialisé : uniquement après formation
	if not l.can_work() and job != "hauler":
		return false
	var new_tool = jd.get("tool")
	if new_tool != null and stock.count(str(new_tool)) <= 0:
		return false
	var old_tool = DataRegistry.find("jobs", "jobs", l.job).get("tool")
	if old_tool != null:
		stock.add(str(old_tool), 1)
	if new_tool != null:
		stock.take(str(new_tool), 1)
	if task_board != null:
		task_board.call("release", l)
	l.set_job(job)
	return true


## Mode auto du départ : les outils du chariot vont aux premiers lutins (data/start.json › auto_jobs).
func auto_assign_jobs() -> void:
	var order: Array = DataRegistry.get_table("start").get("auto_jobs", [])
	var i := 0
	for job: String in order:
		if i >= lutins.size():
			break
		if change_job(lutins[i], job):
			i += 1


func remove_lutin(l: Lutin) -> void:
	_searches.erase(l.id)
	if task_board != null:
		task_board.call("release", l)
	if l.weapon != "":
		stock.add(l.weapon, 1)
	if l.armor != "":
		stock.add(l.armor, 1)
	var tool = DataRegistry.find("jobs", "jobs", l.job).get("tool")
	if tool != null:
		stock.add(str(tool), 1)
	lutins.erase(l)
	lutin_removed.emit(l.id)
	bury(l)


## Enterre un lutin mort dans la première case libre du cimetière (une pierre tombale apparaît).
func bury(l: Lutin) -> void:
	if structures == null:
		return
	for c: Vector3i in cemetery:
		if structures.at(c).is_empty():
			structures.add("tombstone", c, true, {"epitaph": l.name})
			EventBus.alert.emit("mort", "%s repose au cimetière." % l.name)
			return
	EventBus.alert.emit("alerte", "Pas de place au cimetière pour %s (Zones › Cimetière)." % l.name)


## Point de réserve le plus proche qui accepte l'objet (charrette ou zone de réserve). "" = n'importe quoi.
func store_near(cell: Vector3i, item: String = "") -> Vector3i:
	var best := stores.nearest(cell, item, stock.pos)
	var rack := _rack_near(cell, item)
	if rack.y >= 0 and (Vector3(cell).distance_to(Vector3(rack)) < Vector3(cell).distance_to(Vector3(best)) + 30.0):
		return rack  # armes : on préfère le râtelier qui les accepte
	return best


## Râtelier d'armes bâti qui accepte cette arme (filtre « all », « flintlock », « spear »), le plus proche.
func _rack_near(cell: Vector3i, item: String) -> Vector3i:
	if structures == null or item == "" or DataRegistry.find("equipment", "weapons", item).is_empty():
		return Vector3i(-1, -1, -1)
	var best := Vector3i(-1, -1, -1)
	var bd := INF
	for s: Dictionary in structures.built_with_tag("weapons"):
		if not rack_accepts(s, item):
			continue
		var d := Vector3(cell).distance_to(Vector3(s["cell"]))
		if d < bd:
			bd = d
			best = s["cell"]
	return best


static func rack_accepts(s: Dictionary, item: String) -> bool:
	var f := str(s.get("rack", "all"))
	return f == "all" or f == item


func at_store(cell: Vector3i, item: String = "") -> bool:
	return _near(cell, store_near(cell, item), 2)


## Crée une zone de réserve. Renvoie le nombre de cases retenues.
func add_store_cells(cells: Array) -> int:
	var id := stores.add_zone(cells)
	return 0 if id < 0 else stores.find(id)["cells"].size()


func remove_store_cells(cells: Array) -> void:
	stores.remove_cells(cells)


func find_lutin(id: int) -> Lutin:
	for l in lutins:
		if l.id == id:
			return l
	return null


func to_dict() -> Dictionary:
	var ls := []
	for l in lutins:
		ls.append(l.to_dict())
	var cem := cemetery.map(func(c: Vector3i) -> Array: return [c.x, c.y, c.z])
	return {
		"lutins": ls,
		"stock": stock.to_dict(),
		"next_id": next_id,
		"zones": stores.to_dict(),
		"cemetery": cem,
		"cart_yaw": cart_yaw
	}


func from_dict(d: Dictionary) -> void:
	lutins.clear()
	for ld: Dictionary in d.get("lutins", []):
		var l := Lutin.new()
		l.from_dict(ld)
		lutins.append(l)
		lutin_added.emit(l)
	stock.from_dict(d.get("stock", {}))
	next_id = int(d.get("next_id", lutins.size() + 1))
	stores.from_dict(d.get("zones", []))
	cart_yaw = float(d.get("cart_yaw", 0.0))
	cemetery.clear()
	for e: Array in d.get("cemetery", []):
		cemetery.append(Vector3i(int(e[0]), int(e[1]), int(e[2])))
	if d.has("stores"):  # sauvegarde 1.0.1 : une seule zone qui accepte tout
		stores.add_zone(d["stores"].map(func(e: Array) -> Vector3i: return Vector3i(int(e[0]), int(e[1]), int(e[2]))))
