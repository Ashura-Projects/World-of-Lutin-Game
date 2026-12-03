class_name Pathfinder
extends RefCounted

static var last_visited: int = 0  # nœuds explorés par la dernière recherche (budget par tick)
## A* sur la grille de blocs. Case marchable = air (et pas d'eau) avec un bloc solide dessous.
## Déplacements : 4 voisins horizontaux, en montant ou descendant d'1 bloc max (le lutin fait 1 bloc de haut).


static func walkable(world: VoxelWorld, p: Vector3i) -> bool:
	if not world.in_bounds(p) or p.y < 1:
		return false
	var here := world.get_block(p)
	if world.types.solid[here] == 1 or world.types.liquid[here] == 1:
		return false
	var below := world.get_block(p + Vector3i.DOWN)
	return (
		world.types.solid[below] == 1
		or world.ladders.has(p)
		or world.types.climb[here] == 1
		or world.types.climb[below] == 1
	)


## Case marchable la plus proche verticalement (pour poser un lutin ou viser un bloc).
static func snap(world: VoxelWorld, p: Vector3i, search: int = 6) -> Vector3i:
	for dy in range(0, search + 1):
		for s: int in [1, -1]:
			var q := p + Vector3i(0, dy * s, 0)
			if walkable(world, q):
				return q
	return Vector3i(-1, -1, -1)


const _DIRS: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]


## Voisins atteignables. Version rapide (1.5) : chaque bloc n'est lu qu'une fois (même règle que walkable()).
static func neighbors(world: VoxelWorld, p: Vector3i) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var solid := world.types.solid
	var liquid := world.types.liquid
	var climb := world.types.climb
	var head_free := solid[world.get_block(p + Vector3i.UP)] == 0
	var sx := world.size.x
	var sz := world.size.z
	for d: Vector3i in _DIRS:
		var q := p + d
		if q.x < 0 or q.z < 0 or q.x >= sx or q.z >= sz:
			continue
		var b0 := world.get_block(q)
		var bd := world.get_block(q + Vector3i.DOWN)
		var cl := climb[b0] == 1 or climb[bd] == 1  # échafaudage : dedans ou dessus
		if q.y >= 1 and solid[b0] == 0 and liquid[b0] == 0 and (solid[bd] == 1 or cl or world.ladders.has(q)):
			out.append(q)  # même hauteur (ou pied sur un barreau d'échelle)
			continue
		if head_free and solid[b0] == 1:
			var up := q + Vector3i.UP
			var b1 := world.get_block(up)
			if up.y < world.size.y and solid[b1] == 0 and liquid[b1] == 0:
				out.append(up)  # marche montante (tête libre au départ)
				continue
		if solid[b0] == 0 and q.y >= 2 and solid[bd] == 0 and liquid[bd] == 0:
			if solid[world.get_block(q + Vector3i(0, -2, 0))] == 1:
				out.append(q + Vector3i.DOWN)
	var here_climb := climb[world.get_block(p)] == 1
	if here_climb or (not world.ladders.is_empty() and world.ladders.has(p)):  # échelle, échafaudage : monter, descendre
		for v: Vector3i in [p + Vector3i.UP, p + Vector3i.DOWN]:
			var bv := world.get_block(v)
			if solid[bv] == 1 or v.y < 1 or v.y >= world.size.y:
				continue
			if world.ladders.has(v) or climb[bv] == 1 or (v.y > p.y and here_climb):
				out.append(v)  # en haut d'un échafaudage : on sort sur le plancher
	return out


## Coût d'un pas : les routes accélèrent (speed_mult du bloc sous les pieds).
static func step_cost(world: VoxelWorld, q: Vector3i) -> float:
	return 1.0 / world.types.speed[world.get_block(q + Vector3i.DOWN)]


## Chemin de `from` à `to` (inclus). Vide si impossible. `near` : accepte d'arriver à côté de la cible.
static func find(
	world: VoxelWorld, from: Vector3i, to: Vector3i, max_nodes: int = 20000, near: bool = false, reach_up: int = 1
) -> Array[Vector3i]:
	var s := PathSearch.new(world, from, to, max_nodes, near, reach_up)
	while s.status == PathSearch.Status.RUNNING:
		s.step(1 << 30)
	last_visited = s.visited
	return s.path


## Numéro unique d'une case (clés des dictionnaires de l'A*).
static func cell_id(world: VoxelWorld, p: Vector3i) -> int:
	return p.x + world.size.x * (p.z + world.size.z * p.y)


static func id_cell(world: VoxelWorld, i: int) -> Vector3i:
	var sx := world.size.x
	var sz := world.size.z
	return Vector3i(i % sx, i / (sx * sz), (i / sx) % sz)


## `a` (case du lutin) est à portée de `b` : 1 case à l'horizontale, de 1 bloc plus bas à `reach_up` blocs plus haut.
static func _adjacent(a: Vector3i, b: Vector3i, reach_up: int = 1) -> bool:
	var d := (a - b).abs()
	var dy := b.y - a.y
	return d.x + d.z <= 1 and dy >= -2 and dy <= reach_up


static func _h(a: Vector3i, b: Vector3i) -> float:
	var d := (a - b).abs()
	return float(d.x + d.y + d.z) * 0.6


## Balade sans recherche (1.5) : `steps` pas sur les cases voisines, attirés vers `toward` (ou au hasard si
## toward.y < 0). Coûte quelques lectures de blocs au lieu d'une recherche A* ; les détours en boucle sont coupés.
static func stroll(world: VoxelWorld, from: Vector3i, toward: Vector3i, steps: int) -> Array[Vector3i]:
	var path: Array[Vector3i] = [from]
	var idx := {from: 0}
	var cur := from
	for i in steps:
		var nbs := neighbors(world, cur)
		if nbs.is_empty():
			break
		var nxt: Vector3i = nbs[Rng.randi_range(0, nbs.size() - 1)]
		if toward.y >= 0 and Rng.randi_range(0, 9) < 7:
			var best := INF
			for q: Vector3i in nbs:
				var dd := absi(q.x - toward.x) + absi(q.z - toward.z)
				if dd < best:
					best = dd
					nxt = q
		cur = nxt
		if idx.has(cur):  # boucle : on coupe le détour
			path = path.slice(0, int(idx[cur]) + 1)
			idx = {}
			for k in path.size():
				idx[path[k]] = k
		else:
			idx[cur] = path.size()
			path.append(cur)
		if cur.x == toward.x and cur.z == toward.z:
			break
	return path
