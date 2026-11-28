class_name LutinGravity
extends RefCounted
## Gravité (1.4.2) : un lutin dont le sol a disparu (bloc creusé, enlevé) tombe jusqu'au premier sol
## en dessous, à la vitesse « fall_speed » (data/population.json). Un lutin emmuré par un bloc posé
## remonte sur la première case libre. Pendant la chute il ne fait rien ; à l'atterrissage, sa tâche
## en cours est relâchée (elle sera reprise) et il repart de là.


## Renvoie true si le lutin tombe (ou vient d'être remis debout) pendant ce tick.
static func fall(colony: Colony, l: Lutin) -> bool:
	var w: VoxelWorld = colony.world
	var c := l.cell
	if Pathfinder.walkable(w, c) or not w.in_bounds(c):
		return false
	if w.types.liquid[w.get_block(c)] == 1 or w.types.liquid[w.get_block(c + Vector3i.DOWN)] == 1:
		return false  # dans l'eau : il nage, pas de chute
	var land := landing(w, c)
	if land.y < 0:
		return false
	var speed := float(colony._move.get("fall_speed", 8.0)) / float(GameClock.ticks_per_second())
	_stop(colony, l)
	if land.y > c.y:  # emmuré : remis sur la case libre au-dessus
		l.place_at(land)
		return true
	l.pos = Vector3(land.x + 0.5, maxf(float(land.y), l.pos.y - speed), land.z + 0.5)
	if l.pos.y <= float(land.y) + 0.001:
		l.place_at(land)
	return true


## Case où le lutin atterrit : premier sol en dessous ; s'il est dans un bloc plein, première case libre au-dessus.
static func landing(w: VoxelWorld, c: Vector3i) -> Vector3i:
	if w.types.solid[w.get_block(c)] == 1:
		for dy in range(1, w.size.y):
			var q := c + Vector3i(0, dy, 0)
			if not w.in_bounds(q):
				break
			if Pathfinder.walkable(w, q):
				return q
		return Vector3i(-1, -1, -1)
	for y in range(c.y - 1, 0, -1):
		var q := Vector3i(c.x, y, c.z)
		if Pathfinder.walkable(w, q):
			return q
		if w.types.liquid[w.get_block(q)] == 1:
			return q  # tombe dans l'eau
	return Vector3i(-1, -1, -1)


static func _stop(colony: Colony, l: Lutin) -> void:
	colony._searches.erase(l.id)
	l.pending_path = false
	l.path = []
	l.path_i = 0
	if l.task_id >= 0 and colony.task_board != null:
		colony.task_board.call("path_failed", l)  # tâche relâchée, reprise plus tard
	l.state = Lutin.State.IDLE
