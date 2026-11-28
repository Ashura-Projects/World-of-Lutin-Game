class_name MeshMerge
extends RefCounted
## Fusion des pièces d'un modèle en primitives (1.5) : les petites pièces fixes d'un même pivot (tête, yeux,
## chapeau, ceinture…) deviennent un seul maillage à couleurs de sommets. Un lutin passe d'une trentaine d'appels
## de dessin à 5. Les maillages fusionnés sont mis en cache : les lutins identiques partagent le même.

static var _cache: Dictionary = {}  # signature -> ArrayMesh
static var _mats: Dictionary = {}  # "plain" / "metal" -> matériau partagé


## Fusionne les feuilles (MeshInstance3D sans enfant, matériau sans lueur) de `pivot`, et son propre maillage
## si `pivot` est un MeshInstance3D. Les pièces lumineuses ou animées restent à part.
static func merge_leaves(pivot: Node3D) -> void:
	var parts: Array = []  # [mesh, transform, material]
	if pivot is MeshInstance3D and _mergeable(pivot):
		parts.append([pivot.mesh, Transform3D.IDENTITY, pivot.material_override])
	var leaves: Array[MeshInstance3D] = []
	for c in pivot.get_children():
		if c is MeshInstance3D and c.get_child_count() == 0 and _mergeable(c):
			leaves.append(c)
			parts.append([c.mesh, c.transform, c.material_override])
	if parts.size() < 2:
		return
	var sig := _signature(parts)
	var mesh: ArrayMesh = _cache.get(sig) if sig != "" else null
	if mesh == null:
		mesh = _build(parts)
		if sig != "":
			_cache[sig] = mesh
	var target: MeshInstance3D
	if pivot is MeshInstance3D and _mergeable(pivot):
		target = pivot
	else:
		target = MeshInstance3D.new()
		target.name = "merged"
		pivot.add_child(target)
	target.mesh = mesh
	target.material_override = null
	for l in leaves:
		pivot.remove_child(l)
		l.free()  # retirée de l'arbre : libérée tout de suite


static func _mergeable(mi: MeshInstance3D) -> bool:
	var m := mi.material_override as StandardMaterial3D
	return (
		m != null
		and not m.emission_enabled
		and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
		and (mi.mesh is PrimitiveMesh or mi.mesh is ArrayMesh)
	)


## Signature des pièces (forme, place, couleur) : deux modèles identiques partagent le même maillage.
static func _signature(parts: Array) -> String:
	var s := PackedStringArray()
	for p: Array in parts:
		var mesh: Mesh = p[0]
		var desc := ""
		if mesh is SphereMesh:
			desc = "S%s,%s,%d,%d" % [mesh.radius, mesh.height, mesh.radial_segments, mesh.rings]
		elif mesh is CylinderMesh:
			desc = ("C%s,%s,%s,%d" % [mesh.top_radius, mesh.bottom_radius, mesh.height, mesh.radial_segments])
		elif mesh is BoxMesh:
			desc = "B%s" % mesh.size
		else:
			return ""  # maillage inconnu : pas de cache
		var m: StandardMaterial3D = p[2]
		s.append("%s|%s|%s|%s|%s" % [desc, p[1], m.albedo_color.to_html(), m.roughness, m.metallic])
	return "\n".join(s)


static func _build(parts: Array) -> ArrayMesh:
	var groups := {"plain": [], "metal": []}
	for p: Array in parts:
		var m: StandardMaterial3D = p[2]
		groups["metal" if m.metallic > 0.3 else "plain"].append(p)
	var out := ArrayMesh.new()
	for g: String in groups:
		if groups[g].is_empty():
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p: Array in groups[g]:
			var mesh: Mesh = p[0]
			var xf: Transform3D = p[1]
			var nb := xf.basis.inverse().transposed()
			var col: Color = (p[2] as StandardMaterial3D).albedo_color
			var a := mesh.surface_get_arrays(0)
			var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var norms: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			if idx.is_empty():
				idx.resize(verts.size())
				for i in verts.size():
					idx[i] = i
			for i in idx:
				st.set_color(col)
				st.set_normal((nb * norms[i]).normalized())
				st.add_vertex(xf * verts[i])
		st.index()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
		out.surface_set_material(out.get_surface_count() - 1, _mat(g))
	return out


static func _mat(kind: String) -> StandardMaterial3D:
	if _mats.has(kind):
		return _mats[kind]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.4 if kind == "metal" else 0.75
	m.metallic = 0.6 if kind == "metal" else 0.0
	_mats[kind] = m
	return m
