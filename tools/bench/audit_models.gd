extends Node
## Audit (1.5) : liste les objets dessinés par le cube gris de secours et les blocs sans case dans l'atlas.
## Usage : godot --headless res://tools/bench/audit_models.tscn

var _done := false


func _process(_d: float) -> void:
	if _done:
		return
	_done = true
	var grey := []
	for b: Dictionary in DataRegistry.get_table("buildings")["buildings"]:
		var m := StructuresView.model(str(b["id"]))
		var meshes := m.find_children("*", "MeshInstance3D", true, false)
		if meshes.size() == 1:
			var mat := (meshes[0] as MeshInstance3D).material_override as StandardMaterial3D
			if mat != null and mat.albedo_color.to_html(false) == "7a6a58":
				grey.append(b["id"])
		m.free()
	print("AUDIT objets_gris=%d %s" % [grey.size(), ", ".join(grey)])
	var atlas: Dictionary = DataRegistry.get_table("atlas")
	print("AUDIT atlas_keys=%s" % str(atlas.keys()).left(300))
	get_tree().quit()
