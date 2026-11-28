class_name Catapults
extends RefCounted
## Catapultes (1.3.1) : on la touche pour Charger (2 pierres), Tirer (toucher la cible, dans l'angle de tir),
## Tourner, Déplacer (deux lutins la poussent ; elle s'oriente dans le sens de la marche).
## Le rocher casse les blocs construits (pas le terrain naturel) et blesse les ennemis autour.

const KINDS := ["catapult", "cannon"]  # 1.5 : le canon (plus puissant, tire plus loin) suit les mêmes règles

static var active: Catapults = null

var sim: GameSim
var shots: Array = []  # rochers en vol : {"from", "to", "t", "dur"}
var _cfg: Dictionary


func _init(s: GameSim) -> void:
	sim = s
	_cfg = DataRegistry.get_table("military").get("catapult", {})
	active = self


## Réglages d'une arme de siège selon son type (data/military.json › catapult / cannon).
static func cfg_of(kind: String) -> Dictionary:
	return DataRegistry.get_table("military").get(kind if KINDS.has(kind) else "catapult", {})


static func is_siege(kind: String) -> bool:
	return KINDS.has(kind)


static func label(kind: String) -> String:
	return "le canon" if kind == "cannon" else "la catapulte"


func get_all() -> Array:
	return sim.structures.items.values().filter(func(s: Dictionary) -> bool: return is_siege(s["kind"]) and s["built"])


func load(s: Dictionary) -> String:
	if s.get("loaded", false):
		return "Déjà chargé."
	var ammo: Dictionary = cfg_of(s["kind"]).get("ammo", {"stone": 2})
	for k: String in ammo:
		if sim.colony.stock.count(k) < int(ammo[k]):
			return "Il faut %d %s pour charger." % [int(ammo[k]), str(Stockpile._resource(k).get("name", k)).to_lower()]
	for k: String in ammo:
		sim.colony.stock.take(k, int(ammo[k]))
	s["loaded"] = true
	return "Canon chargé." if s["kind"] == "cannon" else "Catapulte chargée."


func rotate(s: Dictionary, steps: int) -> void:
	var step := deg_to_rad(float(cfg_of(s["kind"]).get("rotate_step_deg", 15)))
	s["yaw"] = wrapf(float(s.get("yaw", 0.0)) + step * steps, -PI, PI)
	sim.structures.changed.emit()


## Tourne la catapulte face à la cible (servants d'une unité).
func aim(s: Dictionary, target: Vector3i) -> void:
	var c: Vector3i = s["cell"]
	var d := Vector2(target.x - c.x, target.z - c.z)
	if d.length() > 0.5:
		s["yaw"] = atan2(-d.x, -d.y)
		sim.structures.changed.emit()


## Direction « devant » de la catapulte (le rocher part vers -Z tourné de yaw).
static func forward(yaw: float) -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))


func fire(s: Dictionary, target: Vector3i) -> String:
	var cf := cfg_of(s["kind"])
	if not s.get("loaded", false):
		return "Chargez d'abord %s." % label(s["kind"])
	var c: Vector3i = s["cell"]
	var d := Vector2(target.x - c.x, target.z - c.z)
	var rng: Array = cf.get("range", [8, 45])
	if d.length() < float(rng[0]) or d.length() > float(rng[1]):
		return "Hors de portée (%d à %d blocs)." % [int(rng[0]), int(rng[1])]
	if absf(rad_to_deg(forward(float(s.get("yaw", 0.0))).angle_to(d))) > float(cf.get("arc_deg", 40)):
		return "Tournez %s vers la cible." % label(s["kind"])
	s["loaded"] = false
	shots.append(
		{
			"from": Vector3(c) + Vector3(0.5, float(cf.get("muzzle_y", 2.5)), 0.5),
			"to": target,
			"t": 0.0,
			"dur": d.length() / float(cf.get("speed", 14.0)),
			"kind": s["kind"]
		}
	)
	EventBus.sfx.emit("canon" if s["kind"] == "cannon" else "marteau", Vector3(c))
	return "Tir !"


## Chaque tick : les rochers avancent ; à l'impact, ils cassent et blessent.
func tick() -> void:
	if shots.is_empty():
		return
	var dt := 1.0 / GameClock.ticks_per_second()
	for sh: Dictionary in shots.duplicate():
		sh["t"] = float(sh["t"]) + dt
		if float(sh["t"]) >= float(sh["dur"]):
			shots.erase(sh)
			impact(sh["to"], str(sh.get("kind", "catapult")))


func impact(target: Vector3i, kind: String = "catapult") -> int:
	var cf := cfg_of(kind)
	var w := sim.world
	var r := int(cf.get("break_radius", 1))
	var natural: Array = DataRegistry.get_table("military").get("orcs", {}).get("natural_blocks", [])
	var broken := 0
	for dx in range(-r, r + 1):
		for dz in range(-r, r + 1):
			for dy in range(-1, 3):
				var p := target + Vector3i(dx, dy, dz)
				var id := w.get_block(p)
				var b := DataRegistry.block(id)
				if id == 0 or natural.has(str(b.get("id", ""))) or not b.get("diggable", true):
					continue
				w.set_block(p, 0)
				sim.orcs.collapse_above(p)
				broken += 1
	var dmg := float(cf.get("damage", 45))
	for a in sim.fauna.animals.duplicate():
		if (
			sim.fauna.def(a["kind"]).get("enemy", false)
			and Vector3(a["cell"]).distance_to(Vector3(target)) <= float(cf.get("damage_radius", 2.5))
		):
			sim.fauna.damage(a["id"], dmg)
	if Ships.active != null:  # 1.5 : un tir de la côte touche aussi les navires
		ShipCombat.damage_near(Ships.active, target, float(cf.get("damage_radius", 2.5)), dmg)
	EventBus.sfx.emit("pioche", Vector3(target))
	return broken


## Déplacer : deux lutins libres vont la pousser jusqu'à l'endroit choisi.
func move(s: Dictionary, dest: Vector3i, crew: Array = []) -> String:
	var free := sim.colony.lutins.filter(
		func(l: Lutin) -> bool: return l.can_work() and not l.mobilized and l.jailed.y < 0 and l.order.is_empty()
	)
	if not crew.is_empty():
		free = crew.duplicate()  # servants de l'unité qui utilise la catapulte
	free.sort_custom(
		func(a: Lutin, b: Lutin) -> bool:
			return Vector3(a.cell).distance_to(Vector3(s["cell"])) < Vector3(b.cell).distance_to(Vector3(s["cell"]))
	)
	var n := int(cfg_of(s["kind"]).get("pushers", 2))
	if free.size() < n:
		return "Il faut %d lutins libres pour pousser %s." % [n, label(s["kind"])]
	for i in n:
		LutinOrders.give(sim.colony, sim.board, free[i], "push", dest, {"struct": s["id"], "lead": i == 0})
	return "%s et %s poussent %s." % [free[0].name, free[1].name, label(s["kind"])]
