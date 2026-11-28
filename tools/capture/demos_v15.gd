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
