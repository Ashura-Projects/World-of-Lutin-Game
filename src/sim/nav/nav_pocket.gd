class_name NavPocket
extends RefCounted
## Poches fermées (1.5) : petite zone marchable sans sortie (fosse, île, toit…). Un chemin entre une poche et
## l'extérieur est impossible : on le sait en quelques centaines de cases au lieu d'explorer 3000 cases pour rien.
## Le graphe de marche est symétrique (monter d'1 bloc ↔ descendre d'1 bloc), un remplissage depuis la cible suffit.
## Cache par monde (`VoxelWorld.nav_cache`), vidé dès qu'un bloc change.

const CAP := 400  # au-delà, la zone est considérée comme ouverte


## Numéro de poche de la case (>= 1) ou 0 si la zone est grande (ouverte) ou la case non marchable.
static func pocket_of(world: VoxelWorld, p: Vector3i) -> int:
	if not Pathfinder.walkable(world, p):
		return 0
	var cache: Dictionary = world.nav_cache
	var id := Pathfinder.cell_id(world, p)
	if cache.has(id):
		return int(cache[id])
	var seen := {id: true}
	var todo: Array[Vector3i] = [p]
	var i := 0
	while i < todo.size():
		if seen.size() > CAP:
			for k: int in seen:
				cache[k] = 0
			return 0
		var cur := todo[i]
		i += 1
		for nb in Pathfinder.neighbors(world, cur):
			var nid := Pathfinder.cell_id(world, nb)
			if not seen.has(nid):
				seen[nid] = true
				todo.append(nb)
	var pid := int(cache.get(-1, 0)) + 1
	cache[-1] = pid
	for k: int in seen:
		cache[k] = pid
	return pid


## Vrai si aller de `a` à `b` est sûrement impossible (l'une des deux est dans une poche fermée sans l'autre).
static func surely_apart(world: VoxelWorld, a: Vector3i, b: Vector3i) -> bool:
	var pa := pocket_of(world, a)
	var pb := pocket_of(world, b)
	return pa != pb and (pa > 0 or pb > 0)
