class_name HudNaval
extends RefCounted
## Interface navale (1.5) : concepteur de navires, panneau Flotte, navires dans le monde (ShipsView), toucher un
## navire, section « Mer » du menu débug.

var hud: Hud
var game: Node
var designer: ShipDesigner
var fleet: FleetPanel
var view: ShipsView


func setup(h: Hud, g: Node) -> void:
	hud = h
	game = g
	designer = h._free_panel_add(ShipDesigner.new(), Vector2(200, 70))
	fleet = h._free_panel_add(FleetPanel.new(), Vector2(250, 70))
	view = ShipsView.new()
	g.add_child(view)
	view.bind(g.sim.ships)
	g.sim.ships.changed.connect(
		func() -> void:
			if fleet.visible:
				fleet.refresh.call_deferred()
	)
	h.debug_panel.extra_sections.append(["Mer (1.5)", _debug_items])


## Toucher un navire : le vôtre ouvre la Flotte, les autres disent qui ils sont. true si un navire est touché.
func on_tap(screen: Vector2) -> bool:
	var sh := view.pick(game.camera.cam, screen)
	if sh.is_empty():
		return false
	if sh["owner"] == "player":
		fleet.open(int(sh["id"]))
	elif sh["owner"] == "pirate":
		EventBus.alert.emit(
			"alerte",
			"%s : navire pirate (coque %d). Attaquez-le avec un navire de guerre." % [sh["name"], int(sh["hp"])]
		)
	else:
		EventBus.alert.emit("commerce", "%s : navire marchand." % sh["name"])
	return true


func _debug_items() -> Array:
	var sim: GameSim = game.sim
	var r := sim.rules
	return [
		["Navires instantanés : %s" % ("OUI" if r.free_ships else "non"), _toggle_ships],
		["Navire pirate", func() -> void: Pirates.spawn(sim.ships)],
		["Grand navire pirate", func() -> void: Pirates.spawn(sim.ships, true)],
		["Navire marchand au port", func() -> void: _merchant(sim)],
		["Frégate à l'eau ici", func() -> void: _frigate(sim)]
	]


func _toggle_ships() -> void:
	game.sim.rules.free_ships = not game.sim.rules.free_ships
	hud.debug_panel.refresh.call_deferred()


func _merchant(sim: GameSim) -> void:
	sim.ports.merchant_next_day = 0
	sim.ports.daily(GameClock.day())
	if sim.ports.player_port().is_empty():
		EventBus.alert.emit(
			"alerte", "Il faut une capitainerie (pièce avec table des cartes et bureau du capitaine) au bord de l'eau."
		)


func _frigate(sim: GameSim) -> void:
	var t: Vector3 = game.camera.target
	var c := sim.ships.nav.nearest_water(Vector2i(int(t.x), int(t.z)), 30, 1)
	if c.x < 0:
		EventBus.alert.emit("alerte", "Pas d'eau assez large près d'ici.")
		return
	var id := sim.ships.add_ship(ShipDesign.from_preset("frigate"), c, "player")
	fleet.open(id)
