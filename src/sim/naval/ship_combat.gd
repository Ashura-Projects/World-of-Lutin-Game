class_name ShipCombat
extends RefCounted
## Combat naval (1.5) : un navire en ordre « attaquer » poursuit sa cible et tire une bordée quand elle est à
## portée ; les canonniers à bord servent les canons (2 canons par canonnier) et progressent (compétence
## Artillerie). Les pirates chassent vos navires et bombardent la côte près du village. Un navire à 0 PV coule :
## son équipage nage jusqu'au rivage ; un pirate coulé laisse un butin d'or.


static func cfg() -> Dictionary:
	return ShipDesign.cfg().get("combat", {})


## Canons qui peuvent tirer (côté joueur : selon les canonniers à bord).
static func guns(ships: Ships, sh: Dictionary) -> int:
	var total := int(sh["design"]["cannons"])
	if sh["owner"] != "player":
		return total
	var gunners := 0
	for l in ShipCrew.aboard(ships, sh):
		if sh["crew"][l.id] == "gunner":
			gunners += 1
	return mini(total, gunners * int(ShipDesign.cfg().get("crew", {}).get("cannons_per_gunner", 2)))


static func tick_second(ships: Ships, sh: Dictionary) -> void:
	sh["reload"] = maxf(0.0, float(sh.get("reload", 0.0)) - 1.0)
	var o: Dictionary = sh["order"]
	var target: Dictionary = ships.ships.get(int(o.get("target", -1)), {}) if o.get("kind", "") == "attack" else {}
	if target.is_empty() and sh["owner"] == "pirate":
		target = _pirate_target(ships, sh)
	if target.is_empty() or target["state"] != "afloat":
		if o.get("kind", "") == "attack":
			sh["order"] = {"kind": "anchor"}
		if sh["owner"] == "pirate":
			Pirates.bombard(ships, sh)
		return
	var p: Vector3 = sh["pos"]
	var tp: Vector3 = target["pos"]
	var dist := Vector2(tp.x - p.x, tp.z - p.z).length()
	var rng := float(cfg().get("cannon_range", 28))
	if dist > rng * 0.8 and GameClock.tick_index % (GameClock.ticks_per_second() * 4) < GameClock.ticks_per_second():
		var to := ships.col_of(target)
		if sh["path"].is_empty() or Vector2(to - sh["order"].get("to", to)).length() > 4.0:
			sh["order"] = {"kind": "attack", "target": target["id"], "to": to}
			ships._route(sh, to)
	if dist <= rng and float(sh["reload"]) <= 0.0:
		fire(ships, sh, target)


static func _pirate_target(ships: Ships, sh: Dictionary) -> Dictionary:
	var r := float(ShipDesign.cfg().get("pirates", {}).get("aggro_radius", 45))
	var p: Vector3 = sh["pos"]
	return ships.nearest(Vector3i(floori(p.x), 0, floori(p.z)), r, "player")


## Bordée : la moitié des canons tire (un bord), chaque boulet a sa chance de toucher.
static func fire(ships: Ships, sh: Dictionary, target: Dictionary) -> int:
	var n := guns(ships, sh) / 2
	if n <= 0:
		return 0
	sh["reload"] = float(cfg().get("reload_s", 8))
	var chance := float(cfg().get("hit_chance", 0.65))
	var gunners := []
	if sh["owner"] == "player":
		for l in ShipCrew.aboard(ships, sh):
			if sh["crew"][l.id] == "gunner":
				gunners.append(l)
				chance += float(cfg().get("skill_per_level", 0.02)) * Soldiering.skill_level(l, "gunnery")
	var p: Vector3 = sh["pos"]
	var tp: Vector3 = target["pos"]
	var dur := Vector2(tp.x - p.x, tp.z - p.z).length() / float(cfg().get("shot_speed", 30))
	var balls := int(cfg().get("max_balls", 8))  # boulets dessinés par bordée (chacun porte sa part des dégâts)
	for i in mini(n, balls):
		var hit := Rng.randf() < chance
		var miss := Vector3(Rng.randf_range(-3, 3), 0, Rng.randf_range(-3, 3)) if not hit else Vector3.ZERO
		ships.shots.append(
			{
				"from": p + Vector3(0, ShipDesign.deck_y(sh["design"]), 0),
				"to": tp + miss,
				"t": -0.08 * i,
				"dur": dur,
				"target": int(target["id"]) if hit else -1,
				"dmg": float(cfg().get("damage", 14)) * maxf(1.0, n / float(balls)),
				"owner": sh["owner"]
			}
		)
	for l: Lutin in gunners:
		Soldiering.add_skill_xp(l, "gunnery", 2.0)
	EventBus.sfx.emit("canon", p)
	return n


## Boulets en vol ; à l'arrivée : dégâts au navire visé, ou à la côte (blocs construits cassés).
static func tick_shots(ships: Ships, dt: float) -> void:
	for s: Dictionary in ships.shots.duplicate():
		s["t"] = float(s["t"]) + dt
		if float(s["t"]) < float(s["dur"]):
			continue
		ships.shots.erase(s)
		var tid := int(s.get("target", -1))
		if tid >= 0 and ships.ships.has(tid):
			damage(ships, ships.ships[tid], float(s["dmg"]), str(s.get("owner", "")))
		elif s.get("land", false):
			var to: Vector3 = s["to"]
			ships.sim.catapults.impact(Vector3i(floori(to.x), floori(to.y), floori(to.z)), "cannon")


static func damage(ships: Ships, sh: Dictionary, amount: float, by: String = "") -> void:
	sh["hp"] = float(sh["hp"]) - amount
	if float(sh["hp"]) > 0.0:
		return
	var p: Vector3 = sh["pos"]
	if sh["owner"] == "pirate" and by == "player":
		var loot: Array = cfg().get("loot_gold", [20, 60])
		var g := Rng.randi_range(int(loot[0]), int(loot[1]))
		ships.sim.colony.stock.add("gold", g)
		EventBus.alert.emit("info", "Navire pirate coulé ! Butin : %d or." % g)
	elif sh["owner"] == "player":
		EventBus.alert.emit("alerte", "%s a coulé ! L'équipage nage vers le rivage." % sh["name"])
	EventBus.sfx.emit("canon", p)
	ships.remove_ship(int(sh["id"]))


## Un boulet de canon de la côte (Catapults) touche les navires autour du point d'impact.
static func damage_near(ships: Ships, cell: Vector3i, radius: float, dmg: float) -> void:
	for sh: Dictionary in ships.ships.values().duplicate():
		var p: Vector3 = sh["pos"]
		if sh["state"] == "afloat" and Vector2(p.x - cell.x, p.z - cell.z).length() <= radius + 1.5:
			damage(ships, sh, dmg, "player")
