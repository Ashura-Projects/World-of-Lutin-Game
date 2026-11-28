class_name RowboatModel
extends RefCounted
## Barque à rames (1.5) : coque arrondie pointue aux deux bouts, plat-bord sombre, deux bancs, deux paires de rames.


static func build() -> Node3D:
	var root := Node3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ns := 10
	var nu := 4
	for side: float in [1.0, -1.0]:
		for s in ns:
			var a := _sec(-1.6 + 3.2 * s / ns, nu)
			var b := _sec(-1.6 + 3.2 * (s + 1) / ns, nu)
			for i in nu:
				var col := Color(ShipModel.DARK if i == 0 else (ShipModel.WOOD if i % 2 == 0 else ShipModel.WOOD2))
				ShipModel._quad(
					st,
					Vector3(a[i].x * side, a[i].y, a[i].z),
					Vector3(b[i].x * side, b[i].y, b[i].z),
					Vector3(b[i + 1].x * side, b[i + 1].y, b[i + 1].z),
					Vector3(a[i + 1].x * side, a[i + 1].y, a[i + 1].z),
					col,
					side > 0.0
				)
	ShipModel._box(st, Vector3(0, -0.12, 0), Vector3(0.9, 0.04, 2.4), Color(ShipModel.DECK2))  # plancher
	for z: float in [-0.6, 0.4]:  # bancs
		ShipModel._box(st, Vector3(0, 0.12, z), Vector3(1.3, 0.06, 0.25), Color(ShipModel.DECK))
		for sx: float in [1.0, -1.0]:  # rames
			ShipModel._beam(st, Vector3(sx * 0.55, 0.28, z), Vector3(sx * 1.7, -0.25, z + 0.3), 0.06, Color("8a6440"))
			ShipModel._box(st, Vector3(sx * 1.75, -0.28, z + 0.32), Vector3(0.08, 0.04, 0.3), Color("8a6440"))
	root.add_child(ShipModel._mesh(st, true))
	return root


## Section de la coque à la position z : du plat-bord (u = 0) à la quille.
static func _sec(z: float, n: int) -> Array[Vector3]:
	var t := clampf(z / 1.6, -1.0, 1.0)
	var hw := 0.72 * sqrt(maxf(0.0, 1.0 - pow(absf(t), 2.4)))
	var top := 0.32 + 0.12 * t * t
	var out: Array[Vector3] = []
	for i in n + 1:
		var u := float(i) / n
		out.append(Vector3(hw * sqrt(maxf(0.0, 1.0 - pow(u, 3.0))), lerpf(top, -0.3, u), z))
	return out
