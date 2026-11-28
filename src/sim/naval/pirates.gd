class_name Pirates
extends RefCounted
## Pirates (1.5) : comme les bandits, mais en mer. Sur une carte avec de l'eau libre, un navire pirate arrive du
## bord de la carte de temps en temps (chaloupe armée, puis frégate), chasse vos navires et bombarde la côte près
## du village. Coulés, ils laissent un butin d'or. Valeurs : data/naval.json › pirates.

const NAMES := ["La Mouette Noire", "Le Requin Gris", "La Veuve Rouge", "Le Crâne Hardi", "La Murène", "Le Corbeau"]


static func cfg() -> Dictionary:
	return ShipDesign.cfg().get("pirates", {})


static func count(ships: Ships) -> int:
	return ships.ships.values().filter(func(s: Dictionary) -> bool: return s["owner"] == "pirate").size()


## Chaque matin : peut-être un nouveau navire pirate (si la carte a de la mer).
static func daily(ships: Ships, day: int) -> void:
	var c := cfg()
	if GameRules.active != null and GameRules.active.mode in ["tutorial", "battle"]:
		return
	if day < int(c.get("first_day", 6)) or day < int(ships.pirate_next_day) or count(ships) >= int(c.get("max", 3)):
		return
	ships.pirate_next_day = day + int(c.get("every_days", 5))
	spawn(ships, day >= int(c.get("big_after_day", 20)))


## Fait venir un navire pirate depuis le bord de la carte. Renvoie son id (-1 s'il n'y a pas de mer).
static func spawn(ships: Ships, big: bool = false) -> int:
	var c := cfg()
	var spot := edge_water(ships, int(c.get("spawn_margin", 6)))
	if spot.x < 0:
		return -1
	var d := ShipDesign.from_preset(str(c.get("big_design" if big else "design", "sloop")))
	d["name"] = NAMES[Rng.randi_range(0, NAMES.size() - 1)]
	var id := ships.add_ship(d, spot, "pirate")
	ships.ships[id]["npc_crew"] = int(c.get("crew", 6))
	ships.ships[id]["docked"] = false
	var home := ships.sim.colony.stock.pos
	var coast := ships.nav.nearest_water(Vector2i(home.x, home.z), 40, 1)
	if coast.x >= 0:
		ships.order(id, "move", coast)
	EventBus.alert.emit("alerte", "Des pirates en vue ! %s approche de la côte." % d["name"])
	return id


## Une colonne d'eau libre près du bord de la carte (au hasard, déterministe par la graine).
static func edge_water(ships: Ships, margin: int) -> Vector2i:
	var w := ships.sim.world
	for i in 60:
		var side := Rng.randi_range(0, 3)
		var t := Rng.randi_range(margin, maxi(margin, (w.size.x if side < 2 else w.size.z) - margin - 1))
		var c := Vector2i(t, margin) if side == 0 else Vector2i(t, w.size.z - 1 - margin)
		if side >= 2:
			c = Vector2i(margin if side == 2 else w.size.x - 1 - margin, t)
		if ships.nav.fits(c, 1):
			return c
	return Vector2i(-1, -1)


## Sans navire à chasser : bombarde un bâtiment près du village s'il est à portée, sinon s'en approche.
static func bombard(ships: Ships, sh: Dictionary) -> void:
	var home := ships.sim.colony.stock.pos
	var p: Vector3 = sh["pos"]
	var dist := Vector2(home.x - p.x, home.z - p.z).length()
	var r := float(cfg().get("bombard_radius", 24))
	if dist > r:
		var idle: bool = sh["path"].is_empty() and not ships._searches.has(int(sh["id"]))
		if idle and GameClock.tick_index >= int(sh.get("route_wait", 0)):
			var coast := ships.nav.nearest_water(Vector2i(home.x, home.z), 40, 1)
			if coast.x >= 0:
				ships.order(sh["id"], "move", coast)
		return
	if float(sh.get("reload", 0.0)) > 0.0:
		return
	sh["reload"] = float(ShipCombat.cfg().get("reload_s", 8)) * float(cfg().get("bombard_reload_mult", 1.5))
	var sp := int(cfg().get("bombard_spread", 6))
	var target := home + Vector3i(Rng.randi_range(-sp, sp), 0, Rng.randi_range(-sp, sp))
	target = Pathfinder.snap(ships.sim.world, target)
	if target.y < 0:
		return
	ships.shots.append(
		{
			"from": p + Vector3(0, ShipDesign.deck_y(sh["design"]), 0),
			"to": Vector3(target),
			"t": 0.0,
			"dur": dist / float(ShipCombat.cfg().get("shot_speed", 30)),
			"target": -1,
			"dmg": 0.0,
			"owner": "pirate",
			"land": true
		}
	)
	EventBus.sfx.emit("canon", p)
