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
