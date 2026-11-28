class_name NavHeap
extends RefCounted
## Tas binaire d'entiers (1.5) pour l'A* : clé = priorité quantifiée (bits hauts) + numéro de case (bits bas).
## Beaucoup plus rapide que des tableaux [f, compteur, case] ; l'ordre reste déterministe (égalité → plus petite case).

const CELL_BITS := 34
const CELL_MASK := (1 << CELL_BITS) - 1
const F_SCALE := 64.0

var data := PackedInt64Array()
var size: int = 0


static func key(f: float, cell: int) -> int:
	return (int(f * F_SCALE) << CELL_BITS) | cell


func is_empty() -> bool:
	return size == 0


func push(k: int) -> void:
	if size >= data.size():
		data.resize(maxi(64, data.size() * 2))
	var i := size
	size += 1
	while i > 0:
		var parent := (i - 1) >> 1
		var pk := data[parent]
		if pk <= k:
			break
		data[i] = pk
		i = parent
	data[i] = k


## Retire la plus petite clé et renvoie son numéro de case.
func pop_cell() -> int:
	var top := data[0]
	size -= 1
	if size > 0:
		var last := data[size]
		var i := 0
		while true:
			var l := i * 2 + 1
			if l >= size:
				break
			var r := l + 1
			var m := l
			if r < size and data[r] < data[l]:
				m = r
			if data[m] >= last:
				break
			data[i] = data[m]
			i = m
		data[i] = last
	return top & CELL_MASK
