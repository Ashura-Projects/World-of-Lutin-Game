class_name WagonDialog
extends RefCounted
## Fiche d'un chariot (1.5) : cargaison, charger depuis la réserve par groupe, décharger, déplacer.


static func fill(d: ObjectDialog, s: Dictionary) -> void:
	var sim: GameSim = d.game.sim
	var cargo: Dictionary = s.get("cargo", {})
	var parts := PackedStringArray()
	for k: String in cargo:
		parts.append("%d %s" % [int(cargo[k]), str(Stockpile._resource(k).get("name", k)).to_lower()])
	d._label("Cargaison : %d / %d" % [Wagons.load_of(s), Wagons.capacity()], 20, UiStyle.GOLD)
	d._label(", ".join(parts) if not parts.is_empty() else "Vide.", 18)
	var row := d._row()
	var i := 0
	for g: String in Wagons.GROUPS:
		if i == 3:
			row = d._row()
		d._button(
			row,
			"Charger : %s" % Wagons.GROUPS[g],
			func() -> void: d._say(Wagons.load_from_stock(sim.colony.stock, s, g)),
			250
		)
		i += 1
	row = d._row()
	d._button(row, "Décharger", func() -> void: d._say(Wagons.unload(sim, s)), 200)
	d._button(
		row,
		"Déplacer…",
		func() -> void:
			d._pick(
				"Touchez où mener le chariot",
				func(c: Vector3i) -> void: EventBus.alert.emit("info", Wagons.move(sim, s, c))
			),
		200
	)
