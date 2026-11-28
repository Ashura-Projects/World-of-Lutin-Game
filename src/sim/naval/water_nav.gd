class_name WaterNav
extends RefCounted
## Navigation des navires (1.5) : une colonne est navigable si son dessus est de l'eau assez profonde, sans
## pont ni ponton. Un navire passe si sa colonne et ses voisines (marge) sont navigables. Recherche A* en 2D,
## incrémentale (budget de cases par tick) comme celle des lutins. Cache des colonnes vidé quand le monde change.

var world: VoxelWorld
var _cache: Dictionary = {}  # Vector2i -> hauteur de l'eau (y de la case d'eau du dessus) ou -1
var _ver: int = -1


func _init(w: VoxelWorld) -> void:
	world = w


## Hauteur de la surface de l'eau de la colonne (case d'eau du dessus), -1 si ce n'est pas de l'eau libre.
func water_y(c: Vector2i) -> int:
	if _ver != world.edit_version:
		_cache.clear()
		_ver = world.edit_version
	if _cache.has(c):
		return _cache[c]
	var out := -1
	if c.x >= 0 and c.y >= 0 and c.x < world.size.x and c.y < world.size.z:
		for y in range(world.size.y - 1, 0, -1):
			var b := world.get_block(Vector3i(c.x, y, c.y))
			if b == 0:
				continue
			if world.types.liquid[b] == 1:
				var depth := 0
				while depth < 3 and world.types.liquid[world.get_block(Vector3i(c.x, y - depth, c.y))] == 1:
					depth += 1
				out = y if depth >= int(ShipDesign.cfg().get("sailing", {}).get("water_depth_min", 1)) else -1
			break
	_cache[c] = out
	return out


## Le navire tient ici : sa colonne et les colonnes autour (marge en cases) sont de l'eau libre.
func fits(c: Vector2i, margin: int = 1) -> bool:
	for dx in range(-margin, margin + 1):
		for dz in range(-margin, margin + 1):
			if water_y(c + Vector2i(dx, dz)) < 0:
				return false
	return true


## Colonne d'eau navigable la plus proche (spirale), Vector2i(-1, -1) si aucune.
func nearest_water(c: Vector2i, radius: int = 12, margin: int = 1) -> Vector2i:
	for r in range(0, radius + 1):
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var q := c + Vector2i(dx, dz)
				if fits(q, margin):
					return q
	return Vector2i(-1, -1)


## Recherche de route sur l'eau, avancée par petits pas (voir step()).
class Search:
	extends RefCounted
	var nav: WaterNav
	var to: Vector2i
	var margin: int
	var max_nodes: int
	var visited: int = 0
	var done: bool = false
	var ok: bool = false
	var path: Array[Vector2i] = []
	var _heap := NavHeap.new()
	var _g: Dictionary = {}
	var _came: Dictionary = {}
	var _sx: int

	func _init(n: WaterNav, from: Vector2i, target: Vector2i, m: int, cap: int) -> void:
		nav = n
		to = target
		margin = m
		max_nodes = cap
		_sx = n.world.size.x
		if not n.fits(target, m):
			done = true
			return
		var fi := from.x + from.y * _sx
		_g[fi] = 0.0
		_heap.push(NavHeap.key(_h(from), fi))

	func _h(c: Vector2i) -> float:
		var d := (c - to).abs()
		return float(maxi(d.x, d.y)) + 0.4 * float(mini(d.x, d.y))

	## Avance d'au plus `budget` cases ; renvoie le nombre de cases explorées.
	func step(budget: int) -> int:
		var n := 0
		while not done and n < budget:
			if _heap.is_empty() or visited >= max_nodes:
				done = true
				break
			var ci := _heap.pop_cell()
			var cur := Vector2i(ci % _sx, ci / _sx)
			visited += 1
			n += 1
			if cur == to:
				done = true
				ok = true
				path = [cur]
				while _came.has(ci):
					ci = _came[ci]
					path.push_front(Vector2i(ci % _sx, ci / _sx))
				break
			var gc: float = _g[ci]
			for d: Vector2i in [
				Vector2i(1, 0),
				Vector2i(-1, 0),
				Vector2i(0, 1),
				Vector2i(0, -1),
				Vector2i(1, 1),
				Vector2i(1, -1),
				Vector2i(-1, 1),
				Vector2i(-1, -1)
			]:
				var q := cur + d
				if not nav.fits(q, margin):
					continue
				var ng := gc + (1.41 if d.x != 0 and d.y != 0 else 1.0)
				var qi := q.x + q.y * _sx
				if ng < _g.get(qi, INF):
					_g[qi] = ng
					_came[qi] = ci
					_heap.push(NavHeap.key(ng + _h(q), qi))
		return n
