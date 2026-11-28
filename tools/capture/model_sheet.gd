extends Node3D
## Planche de modèles (1.5) : objets posés sur un sol plat, en rangées, pour les vérifier à l'œil.
## Usage : xvfb-run godot --rendering-driver opengl3 -s tools/capture/capture.gd -- sortie.png
##         res://tools/capture/model_sheet.tscn 4   (liste : variable d'environnement MODELS="cannon,wagon,…")

const DEFAULT := "cannon,wagon,catapult,chancellery_desk,tapestry_faction,stockpile,camp_torch,camp_chest"


func _ready() -> void:
	var kinds := OS.get_environment("MODELS")
	if kinds == "":
		kinds = DEFAULT
	var list := kinds.split(",")
	var cols := mini(4, list.size())
	var sp := float(OS.get_environment("SPACING")) if OS.get_environment("SPACING") != "" else 3.2
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	ground.mesh = pm
	ground.material_override = LutinModel.mat("6a8a4a", 0.95)
	add_child(ground)
	for i in list.size():
		var k := list[i]
		var m: Node3D
		if k.begins_with("lutin:"):
			var lm := LutinModel.new()
			add_child(lm)
			lm.build("militia")
			lm.set_armor(k.substr(6))
			lm.set_weapon("long_sword")
			lm.scale = Vector3.ONE * 2.0
			m = lm
		elif k.begins_with("ship:"):  # ship:frigate:full ou ship:galleon:cut ou ship:man_o_war:layer:2
			var parts := k.split(":")
			var opts := {"mode": parts[2] if parts.size() > 2 else "full"}
			if parts.size() > 3:
				opts["layer" if opts["mode"] == "layer" else "progress"] = float(parts[3])
			var sd := ShipDesign.from_preset(parts[1])
			m = ShipModel.build(sd, opts)
			add_child(m)
			m.position.y = ShipDesign.draft(sd)
		elif k.begins_with("animal:"):
			m = FaunaView.model(k.substr(7))
			add_child(m)
		else:
			m = StructuresView.model(k)
			add_child(m)
		m.position = Vector3((i % cols - (cols - 1) / 2.0) * sp, m.position.y, (i / cols) * sp)
		m.rotation.y = float(OS.get_environment("ROT")) if OS.get_environment("ROT") != "" else 0.5
		var lab := Label3D.new()
		lab.text = k
		lab.font_size = 64
		lab.pixel_size = 0.004
		lab.position = m.position + Vector3(0, 0.05, 1.3)
		lab.rotation.x = -PI / 2.0
		add_child(lab)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("8fb4d8")
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var cam := Camera3D.new()
	var rows := ceili(list.size() / float(cols))
	cam.position = Vector3(0, 3.0 + rows * 1.8, rows * sp * 0.5 + 6.0)
	cam.look_at_from_position(cam.position, Vector3(0, 0.5, (rows - 1) * sp * 0.5))
	cam.fov = 50
	add_child(cam)
	if OS.get_environment("CAM") != "":  # vue imposée : CAM="x,y,z" et LOOK="x,y,z"
		var cp := OS.get_environment("CAM").split_floats(",")
		var lp := PackedFloat64Array([0.0, 0.0, 0.0])
		if OS.get_environment("LOOK") != "":
			lp = OS.get_environment("LOOK").split_floats(",")
		cam.look_at_from_position(Vector3(cp[0], cp[1], cp[2]), Vector3(lp[0], lp[1], lp[2]))
	cam.make_current()
