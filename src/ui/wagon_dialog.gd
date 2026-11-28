class_name WagonDialog
extends RefCounted
## Fiches 1.5 : chariot (cargaison, charger depuis la réserve par groupe, décharger, déplacer), chantier naval
## (concevoir un navire, chantier en cours) et capitainerie (port).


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


static func naval(d: ObjectDialog, s: Dictionary) -> void:
	var sim: GameSim = d.game.sim
	if s["kind"] in ["chart_table", "captain_desk"]:  # meubles de la pièce Capitainerie (1.5.1)
		var room := RoomDetector.room_at(sim.world, sim.structures, s["cell"])
		if room.get("type", "") != "harbor_room":
			(
				d
				. _label(
					"Capitainerie : une pièce fermée (murs, toit, porte) avec une table des cartes et un bureau du capitaine.",
					17
				)
			)
		elif sim.ports.player_port().is_empty():
			d._label("Capitainerie reconnue, mais trop loin de l'eau : rapprochez-la du quai.", 17, UiStyle.GOLD)
		else:
			d._label("Capitainerie : votre port est ouvert, des navires marchands y accostent.", 18, UiStyle.GOLD)
		return
	if s["kind"] == "harbor_office":
		var npc: bool = s.get("npc_port", false)
		d._label(
			"Port marchand." if npc else "Votre port : des navires marchands y accostent tous les quelques jours.", 18
		)
		return
	for sh: Dictionary in sim.ships.ships.values():
		if sh["state"] == "building" and int(sh["shipyard"]) == int(s["id"]):
			var pct := int(100.0 * float(sh["progress"]) / maxf(1.0, float(sh["work_total"])))
			d._label(
				"En chantier : %s — %d %%%s" % [sh["name"], pct, "" if sh["paid"] else " (il manque des matériaux)"],
				18,
				UiStyle.GOLD
			)
	d._label("Affectez des charpentiers de marine (Gestion › Ateliers) : ils construisent le navire sur l'eau.", 16)
	var row := d._row()
	d._button(
		row,
		"Concevoir un navire…",
		func() -> void:
			d.visible = false
			d.game.hud.naval.designer.open(int(s["id"])),
		300
	)
	d._button(
		row,
		"Construire une barque",
		func() -> void:
			var r: Variant = Rowboats.build_at(sim.ships, int(s["id"]), sim.rules.free_ships or sim.rules.free_build)
			d._say(r if r is String else "Une barque est à l'eau (Armée › Flotte)."),
		260
	)
	d._button(
		row,
		"Flotte…",
		func() -> void:
			d.visible = false
			d.game.hud.naval.fleet.open(),
		200
	)
