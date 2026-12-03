class_name Cladding
extends RefCounted
## Revêtements (1.6) : une fine couche posée sur un toit (ou un mur) déjà construit. Seule la face du dessus —
## ou la pente d'un bloc façonné — prend la texture du revêtement (tuiles, ardoises, bardeaux, chaume…) ; le
## bloc garde sa forme et ses autres faces. Coût : la moitié du coût du bloc (arrondie au-dessus), pris en réserve.
## Gomme : creuser le bloc enlève aussi son revêtement.


## Coût d'une plaque de revêtement de ce bloc.
static func cost(block_id: int) -> Dictionary:
	var out := {}
	var c: Dictionary = DataRegistry.block(block_id).get("cost", {})
	for k: String in c:
		out[k] = ceili(float(c[k]) / 2.0)
	return out


## Pose le revêtement sur les blocs touchés (pleins, visibles par le dessus). Renvoie le nombre posé.
static func apply(world: VoxelWorld, stock: Stockpile, cells: Array, block_id: int, free: bool = false) -> int:
	var n := 0
	var c := cost(block_id)
	for p: Vector3i in cells:
		if not world.is_solid(p) or world.cladding.get(p, -1) == block_id or world.get_block(p) == block_id:
			continue
		if world.is_solid(p + Vector3i.UP) and world.get_shape(p + Vector3i.UP) == 0:
			continue  # face du dessus cachée : rien à revêtir
		if not free:
			var ok := true
			for k: String in c:
				ok = ok and stock.count(k) >= int(c[k])
			if not ok:
				EventBus.alert.emit("alerte", "Revêtement : matériaux insuffisants.")
				break
			for k: String in c:
				stock.take(k, int(c[k]))
		world.set_cladding(p, block_id)
		n += 1
	return n
