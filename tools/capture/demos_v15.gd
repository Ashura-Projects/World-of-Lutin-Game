extends RefCounted
## Captures de vérification de la 1.5 : camp, bateaux, cartes, armes, animaux.


static func run(game: Node, action: String) -> void:
	var col: Colony = game.colony
	var c: Vector3i = col.stock.pos
	match action:
		"v15_lutins":
			for i in 20:
				col.spawn_start(c, 1)
			game.camera.distance = 12.0
			game.camera.focus(Vector3(c))
		"v15_camp":
			var ids := []
			for l: Lutin in col.lutins:
				ids.append(l.id)
			for i in 8:
				col.spawn_start(c, 1)
			ids = []
			for l: Lutin in col.lutins:
				ids.append(l.id)
			var units: Units = game.sim.units
			var uid := units.create("Avant-garde", ids[0], ids.slice(1, 14))
			var u: Dictionary = units.units[uid]
			u["guards"] = 3
			UnitSetup.set_role(u, "hunter", u["members"][1])
			UnitSetup.set_role(u, "cook", u["members"][2])
			UnitSetup.set_role(u, "doctor", u["members"][3])
			var at := c + Vector3i(4, 0, -16)
			units.command(uid, "camp", at)
			FieldCamp.finish_now(units, u)
			game.camera.distance = 26.0
			game.camera.focus(Vector3(u["fcamp"]["center"]))
		"v15_armes":
			var st: Structures = game.sim.structures
			st.add("cannon", Pathfinder.snap(game.world, c + Vector3i(2, 0, -4)), true, {"yaw": 0.6})
			st.add("catapult", Pathfinder.snap(game.world, c + Vector3i(-3, 0, -4)), true, {"yaw": 0.0})
			var wid := st.add("wagon", Pathfinder.snap(game.world, c + Vector3i(5, 0, -1)), true)
			Wagons.load_from_stock(col.stock, st.items[wid], "wood")
			col.stock.add("long_sword", 3)
			col.stock.add("chainmail", 3)
			var ids := []
			for l: Lutin in col.lutins:
				ids.append(l.id)
			var units: Units = game.sim.units
			var uid := units.create("Chevaliers", ids[0], ids.slice(1, 4))
			UnitSetup.set_type(units, units.units[uid], "long_swords")
			units.command(uid, "attack", c + Vector3i(0, 0, 3))
			game.camera.distance = 7.0
			game.camera.focus(Vector3(Pathfinder.snap(game.world, c + Vector3i(2, 0, -2))))
		"v15_mer":
			var ships: Ships = game.sim.ships
			var water := ships.nav.nearest_water(Vector2i(c.x, c.z), 60, 2)
			var id := ships.add_ship(ShipDesign.from_preset("frigate"), water, "player")
			var sh: Dictionary = ships.ships[id]
			sh["yaw"] = 1.2
			ShipCrew.auto_fill(ships, sh)
			for l: Lutin in col.lutins:
				if sh["crew"].has(l.id):
					l.ship_id = id
			var pw := ships.nav.nearest_water(water + Vector2i(22, 8), 30, 2)
			var pid := ships.add_ship(ShipDesign.from_preset("sloop"), pw, "pirate")
			ships.ships[pid]["yaw"] = -1.6
			game.camera.distance = 34.0
			game.camera.focus(Vector3(water.x, 24, water.y) + Vector3(8, 0, 3))
		"v15_concepteur":
			var water: Vector2i = game.sim.ships.nav.nearest_water(Vector2i(c.x, c.z), 80, 1)
			var yid: int = game.sim.structures.add(
				"shipyard", Pathfinder.snap(game.world, Vector3i(water.x, c.y, water.y)), true
			)
			game.hud.naval.designer.design = ShipDesign.from_preset("galleon")
			game.hud.naval.designer.view_mode = "cut"
			game.hud.naval.designer.open(yid)
		"v15_flotte":
			var water: Vector2i = game.sim.ships.nav.nearest_water(Vector2i(c.x, c.z), 80, 2)
			var id: int = game.sim.ships.add_ship(ShipDesign.from_preset("frigate"), water, "player")
			ShipCrew.auto_fill(game.sim.ships, game.sim.ships.ships[id])
			game.sim.ships.ships[id]["cargo"] = {"bread": 20, "log": 30}
			game.hud.naval.fleet.open(id)
		"v15_barques":
			var ships: Ships = game.sim.ships
			var water: Vector2i = ships.nav.nearest_water(Vector2i(c.x, c.z), 60, 2)
			var id := ships.add_ship(ShipDesign.from_preset("galleon"), water, "player")
			var sh: Dictionary = ships.ships[id]
			ShipCrew.auto_fill(ships, sh)
			for l: Lutin in col.lutins:
				if sh["crew"].has(l.id):
					l.ship_id = id
			Rowboats.launch(ships, sh, 4)
			ships.fish.add("herring", water + Vector2i(6, 4))
			ships.fish.add("salmon", water + Vector2i(-5, 6))
			game.camera.distance = 22.0
			game.camera.focus(Vector3(water.x, 24, water.y) + Vector3(2, 0, 3))
