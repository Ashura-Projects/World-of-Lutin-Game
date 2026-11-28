class_name PathSearch
extends RefCounted
## Recherche A* incrémentale : avance de quelques nœuds par tick (temps de tick borné sur téléphone).

enum Status { RUNNING, FOUND, FAILED }

var world: VoxelWorld
var to: Vector3i
var near: bool
var reach_up: int
var max_nodes: int
var visited: int = 0
var status: Status = Status.RUNNING
var path: Array[Vector3i] = []
var _heap := NavHeap.new()
var _g: Dictionary = {}  # numéro de case -> coût
var _came: Dictionary = {}  # numéro de case -> numéro de case précédente


func _init(w: VoxelWorld, from: Vector3i, target: Vector3i, max_n: int, near_ok: bool, reach: int) -> void:
	world = w
	to = target
	near = near_ok
	reach_up = reach
	max_nodes = max_n
	if from == target:
		path = [from]
		status = Status.FOUND
		return
	if not w.in_bounds(from):
		status = Status.FAILED  # départ hors de la carte
		return
	if not near_ok and NavPocket.surely_apart(w, from, target):
		status = Status.FAILED  # poche fermée : impossible, on le sait tout de suite
		return
	var fi := Pathfinder.cell_id(w, from)
	_g[fi] = 0.0
	_heap.push(NavHeap.key(Pathfinder._h(from, to), fi))


## Avance d'au plus `budget` nœuds. Renvoie le nombre de nœuds explorés.
func step(budget: int) -> int:
	var n := 0
	var speed := world.types.speed
	while status == Status.RUNNING and n < budget:
		if _heap.is_empty() or visited >= max_nodes:
			status = Status.FAILED
			break
		var ci := _heap.pop_cell()
		var cur := Pathfinder.id_cell(world, ci)
		visited += 1
		n += 1
		if cur == to or (near and Pathfinder._adjacent(cur, to, reach_up)):
			path = _rebuild(ci)
			status = Status.FOUND
			break
		var gc: float = _g[ci]
		for nb in Pathfinder.neighbors(world, cur):
			var ng: float = gc + 1.0 / speed[world.get_block(nb + Vector3i.DOWN)]
			var ni := Pathfinder.cell_id(world, nb)
			if ng < _g.get(ni, INF):
				_g[ni] = ng
				_came[ni] = ci
				_heap.push(NavHeap.key(ng + Pathfinder._h(nb, to), ni))
	return n


func _rebuild(ci: int) -> Array[Vector3i]:
	var out: Array[Vector3i] = [Pathfinder.id_cell(world, ci)]
	while _came.has(ci):
		ci = _came[ci]
		out.append(Pathfinder.id_cell(world, ci))
	out.reverse()
	return out
