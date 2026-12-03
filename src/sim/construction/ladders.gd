class_name Ladders
extends RefCounted
## Échelles (1.6) : posées contre un mur (comme une torche murale), elles s'allongent seules le long du mur, vers le
## bas jusqu'au sol (fond d'un puits, d'une fosse) et vers le haut jusqu'au-dessus du mur (on en sort sur le haut).
## Les cases d'échelle sont marchables et reliées verticalement : les lutins y montent et descendent
## (Pathfinder). Hauteur maximale : data/buildings.json › ladder.max_height.

const DIRS: Array[Vector3i] = [Vector3i(0, 0, 1), Vector3i(1, 0, 0), Vector3i(0, 0, -1), Vector3i(-1, 0, 0)]


## Direction du mur contre lequel l'échelle est posée (ZERO s'il n'y en a pas).
static func wall_dir(world: VoxelWorld, cell: Vector3i) -> Vector3i:
	for d: Vector3i in DIRS:
		if world.is_solid(cell + d):
			return d
	return Vector3i.ZERO


## Cases occupées par l'échelle posée en `cell` : [bas, haut] en nombre de cases sous et au-dessus de `cell`.
static func extent(world: VoxelWorld, cell: Vector3i) -> Vector2i:
	var d := wall_dir(world, cell)
	if d == Vector3i.ZERO:
		return Vector2i.ZERO
	var mh := int(Structures.def("ladder").get("max_height", 16))
	var down := 0
	while down < mh and not world.is_solid(cell + Vector3i(0, -down - 1, 0)):
		var q := cell + Vector3i(0, -down - 1, 0)
		if q.y < 1 or world.types.liquid[world.get_block(q)] == 1 or not world.is_solid(q + d):
			break
		down += 1
	var up := 0
	while up < mh:
		var q := cell + Vector3i(0, up + 1, 0)
		if not world.in_bounds(q) or world.is_solid(q):
			break
		up += 1
		if not world.is_solid(q + d):
			break  # au-dessus du mur : on en sort par le haut
	return Vector2i(down, up)


## Recalcule les cases d'échelle du monde depuis les échelles bâties (appelé quand les objets changent).
static func sync(world: VoxelWorld, structures: Structures) -> void:
	var cells := {}
	for s: Dictionary in structures.items.values():
		if s["kind"] != "ladder" or not s["built"]:
			continue
		var c: Vector3i = s["cell"]
		var e := extent(world, c)
		s["lad"] = [e.x, e.y]
		for y in range(c.y - e.x, c.y + e.y + 1):
			cells[Vector3i(c.x, y, c.z)] = true
	if cells.hash() != world.ladders.hash():
		world.ladders = cells
		world.nav_cache.clear()
