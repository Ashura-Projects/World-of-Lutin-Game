class_name WildModels
extends RefCounted
## Gibier ajouté en 1.5 : buffle sauvage (massif, bosse, cornes recourbées, toison sombre sur l'avant) et dinde
## (corps rond, queue en éventail, caroncule rouge). Primitives fusionnées (MeshMerge).


static func build(kind: String) -> Node3D:
	match kind:
		"buffalo":
			return _buffalo()
		"turkey":
			return _turkey()
	return null


static func _p(
	r: Node3D, mesh: Mesh, col: String, pos: Vector3, sc: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO
) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = LutinModel.mat(col, 0.85)
	mi.position = pos
	mi.scale = sc
	mi.rotation = rot
	r.add_child(mi)


static func _sph() -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 10
	s.rings = 6
	return s


static func _cyl(top: float, bot: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bot
	c.height = h
	c.radial_segments = 6
	c.rings = 1
	return c


static func _buffalo() -> Node3D:
	var r := Node3D.new()
	r.scale = Vector3.ONE * 0.8
	var s := _sph()
	var coat := "4a3628"
	var mane := "2e2018"
	_p(r, s, coat, Vector3(0, 0.95, 0.15), Vector3(1.0, 0.85, 1.6))  # corps
	_p(r, s, mane, Vector3(0, 1.15, -0.45), Vector3(1.1, 1.0, 0.9))  # bosse et toison
	_p(r, s, mane, Vector3(0, 0.95, -0.95), Vector3(0.6, 0.62, 0.7))  # tête
	_p(r, s, "3a2a20", Vector3(0, 0.85, -1.25), Vector3(0.38, 0.32, 0.3))  # mufle
	for sx: float in [-1.0, 1.0]:
		_p(r, _cyl(0.02, 0.07, 0.4), "d8ccb0", Vector3(sx * 0.38, 1.18, -0.95), Vector3.ONE, Vector3(0, 0, -sx * 1.1))
		_p(r, _cyl(0.0, 0.035, 0.2), "d8ccb0", Vector3(sx * 0.55, 1.33, -0.95), Vector3.ONE, Vector3(0, 0, -sx * 0.2))
		_p(r, s, "141010", Vector3(sx * 0.22, 1.05, -1.18), Vector3(0.07, 0.07, 0.07))
		for sz: float in [-0.45, 0.65]:
			_p(r, _cyl(0.09, 0.08, 0.6), coat if sz > 0.0 else mane, Vector3(sx * 0.3, 0.3, sz))
			_p(r, _cyl(0.09, 0.09, 0.08), "1e1612", Vector3(sx * 0.3, 0.04, sz))
	_p(r, _cyl(0.02, 0.04, 0.5), coat, Vector3(0, 0.95, 0.98), Vector3.ONE, Vector3(0.5, 0, 0))
	_p(r, s, mane, Vector3(0, 0.72, 1.18), Vector3(0.12, 0.18, 0.12))
	MeshMerge.merge_leaves(r)
	return r


static func _turkey() -> Node3D:
	var r := Node3D.new()
	var s := _sph()
	_p(r, s, "3a2a24", Vector3(0, 0.36, 0), Vector3(0.42, 0.4, 0.5))  # corps
	for i in 7:  # queue en éventail
		var a := lerpf(-1.1, 1.1, i / 6.0)
		_p(
			r,
			s,
			"6a4a30" if i % 2 == 0 else "8a6a44",
			Vector3(sin(a) * 0.25, 0.5 + cos(a) * 0.22, 0.3),
			Vector3(0.1, 0.32, 0.04),
			Vector3(0, 0, -a)
		)
	_p(r, _cyl(0.04, 0.06, 0.3), "8a7a70", Vector3(0, 0.62, -0.2), Vector3.ONE, Vector3(-0.3, 0, 0))  # cou
	_p(r, s, "b0a8a8", Vector3(0, 0.8, -0.27), Vector3(0.13, 0.13, 0.15))  # tête
	_p(r, _cyl(0.0, 0.03, 0.08), "d8a040", Vector3(0, 0.79, -0.37), Vector3.ONE, Vector3(-PI / 2.0, 0, 0))  # bec
	_p(r, s, "c02a2a", Vector3(0, 0.72, -0.33), Vector3(0.05, 0.12, 0.05))  # caroncule
	for sx: float in [-0.08, 0.08]:
		_p(r, _cyl(0.015, 0.015, 0.2), "c8a060", Vector3(sx, 0.1, 0.0))
	MeshMerge.merge_leaves(r)
	return r
