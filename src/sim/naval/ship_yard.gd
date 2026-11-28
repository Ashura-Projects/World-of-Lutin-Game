class_name ShipYard
extends RefCounted
## Chantier naval (1.5) : un navire en chantier attend ses matériaux (pris à la réserve), puis chaque charpentier de
## marine affecté au chantier reçoit une tâche de travail ; quand tout le travail est fait, le navire est à l'eau.
## Si le chantier naval est démoli, le navire en cours est abandonné et les matériaux rendus.


static func cfg() -> Dictionary:
	return ShipDesign.cfg().get("shipyard", {})


static func try_pay(ships: Ships, sh: Dictionary) -> bool:
	if sh["paid"]:
		return true
	var c := ShipDesign.cost(sh["design"])
	var st := ships.sim.colony.stock
	for k: String in c:
		if st.count(k) < int(c[k]):
			return false
	for k: String in c:
		st.take(k, int(c[k]))
	sh["paid"] = true
	return true


static func build_tick(ships: Ships, sh: Dictionary) -> void:
	var sim := ships.sim
	var yard: Dictionary = sim.structures.items.get(int(sh["shipyard"]), {})
	if yard.is_empty():
		_abandon(ships, sh)
		return
	if not try_pay(ships, sh):
		return
	var staff: Array = sim.production.staff.get(int(yard["id"]), [])
	var busy := {}
	for t: Dictionary in sim.board.tasks.values():
		if t["kind"] == "craft" and int(t.get("struct_id", -1)) == int(yard["id"]):
			for lid: int in t.get("assigned", []):
				busy[lid] = true
	var spots: Array = cfg().get("work_spots", [[0, 0], [2, 0], [0, 2], [2, 2]])
	var work := float(Production.recipe("ship_work").get("work", 10))
	var k := 0
	for lid: int in staff:
		if busy.has(lid):
			continue
		while k < spots.size():
			var sp: Array = spots[k]
			k += 1
			var cell := Pathfinder.snap(sim.world, yard["cell"] + Vector3i(int(sp[0]), 0, int(sp[1])))
			if cell.y < 0 or sim.board._by_cell.has(cell):
				continue
			var tid := sim.board._new_task(
				"craft",
				cell,
				"shipwright",
				work,
				{"recipe": "ship_work", "struct_id": yard["id"], "order": {"done": 0}}
			)
			if tid >= 0:
				sim.board.tasks[tid]["assigned"] = [lid]
			break


## Chantier naval disparu : le navire en chantier est abandonné, ses matériaux reviennent à la réserve.
static func _abandon(ships: Ships, sh: Dictionary) -> void:
	if sh["paid"]:
		var c := ShipDesign.cost(sh["design"])
		for k: String in c:
			ships.sim.colony.stock.add(k, int(c[k]))
	EventBus.alert.emit("alerte", "Chantier naval démoli : %s est abandonné, matériaux rendus." % sh["name"])
	ships.remove_ship(int(sh["id"]))


static func work_done(ships: Ships, yard_id: int, amount: float, l: Lutin) -> void:
	for sh: Dictionary in ships.ships.values():
		if sh["state"] != "building" or int(sh["shipyard"]) != yard_id:
			continue
		var bonus := float(cfg().get("skill_bonus_per_level", 0.05)) * l.job_level("shipwright")
		sh["progress"] = float(sh["progress"]) + amount * (1.0 + bonus)
		if float(sh["progress"]) >= float(sh["work_total"]):
			sh["progress"] = sh["work_total"]
			sh["state"] = "afloat"
			EventBus.alert.emit("info", "%s est à l'eau ! Donnez-lui un équipage (touchez le navire)." % sh["name"])
			EventBus.sfx.emit("fanfare", Vector3(sh["pos"]))
		ships.changed.emit()
		return


static func finish_now(ships: Ships, id: int) -> void:
	var sh: Dictionary = ships.ships.get(id, {})
	if sh.is_empty() or sh["state"] != "building":
		return
	sh["paid"] = true
	sh["progress"] = sh["work_total"]
	sh["state"] = "afloat"
	ships.changed.emit()
