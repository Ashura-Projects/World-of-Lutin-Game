class_name StoreZonesView
extends MultiMeshInstance3D
## Zones de réserve : dalles dorées translucides au sol ; cimetière en vert ; zone portuaire en bleu

var _colony: Colony
var _version: int = -1
var harbor: HarborZone  # zone portuaire (1.5.1), dessinée en bleu


func bind(c: Colony) -> void:
	_colony = c
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.77, 0.62, 0.33, 0.38)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var q := PlaneMesh.new()
	q.size = Vector2(0.92, 0.92)
	q.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	m.vertex_color_use_as_albedo = true
	mm.mesh = q
	multimesh = mm


func _process(_d: float) -> void:
	var hv := harbor.version if harbor != null else 0
	if _colony == null or _colony.stores.version * 100003 + hv == _version:
		return
	_version = _colony.stores.version * 100003 + hv
	var cells := _colony.stores.cells()
	var graves := _colony.cemetery
	var port: Array = harbor.cols.keys() if harbor != null else []
	multimesh.instance_count = cells.size() + graves.size() + port.size()
	var w := _colony.world
	for i in port.size():  # zone portuaire : dalles bleues, sur l'eau comme à terre
		var c: Vector2i = port[i]
		var y := w.surface_y(c.x, c.y)
		for yy in range(w.size.y - 2, y - 1, -1):
			if w.types.liquid[w.get_block(Vector3i(c.x, yy, c.y))] == 1:
				y = yy + 1
				break
		var k := cells.size() + graves.size() + i
		multimesh.set_instance_transform(k, Transform3D(Basis(), Vector3(c.x + 0.5, y + 0.06, c.y + 0.5)))
		multimesh.set_instance_color(k, Color(0.3, 0.55, 0.95, 0.4))
	for i in graves.size():
		multimesh.set_instance_transform(
			cells.size() + i,
			Transform3D(Basis().scaled(Vector3(1, 1, 1)), Vector3(graves[i]) + Vector3(0.5, 0.05, 0.5))
		)
		multimesh.set_instance_color(cells.size() + i, Color(0.35, 0.45, 0.35, 0.5))
	for i in cells.size():
		multimesh.set_instance_color(i, Color(0.77, 0.62, 0.33, 0.38))
		var c: Vector3i = cells[i]
		multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(c) + Vector3(0.5, 0.04, 0.5)))
