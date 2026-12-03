class_name LutinsView
extends Node3D
## Affiche les lutins de la colonie (un LutinModel chacun), lisse leurs déplacements, permet de les sélectionner.

var colony: Colony
var _models: Dictionary = {}  # id -> LutinModel
var _jobs: Dictionary = {}
var _time: float = 0.0
var _frame: int = 0
var _marker: MeshInstance3D
var _structures: Structures  # lits : hauteur du matelas
var group_ids: Dictionary = {}  # lutins choisis en groupe (1.6) : anneau bleu
var _rings: Dictionary = {}
var _zzz: Dictionary = {}  # id lutin -> Label3D « zZz » au-dessus des dormeurs
var selected_id: int = -1


func setup(c: Colony) -> void:
	colony = c
	colony.lutin_added.connect(_add)
	colony.lutin_removed.connect(
		func(id: int) -> void:
			if _models.has(id):
				_models[id].queue_free()
				_models.erase(id)
			if _zzz.has(id):
				_zzz[id].queue_free()
				_zzz.erase(id)
	)
	for l in colony.lutins:
		_add(l)
	# nouvelles couleurs de faction : on rhabille les soldats (le modèle est reconstruit au prochain cadre)
	EventBus.faction_changed.connect(
		func() -> void:
			for id: int in _jobs:
				_jobs[id] = ""
	)
	_marker = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.38
	ring.outer_radius = 0.46
	_marker.mesh = ring
	_marker.material_override = LutinModel.mat("c49e54", 0.4, 0.0, 1.5)
	_marker.visible = false
	add_child(_marker)


func _add(l: Lutin) -> void:
	var m := LutinModel.new()
	add_child(m)
	m.build(l.job, _age_scale(l))
	m.position = l.pos
	_models[l.id] = m
	_jobs[l.id] = l.job + ":" + l.age_stage()


func _age_scale(l: Lutin) -> float:
	var scale := 1.0
	for a: Dictionary in DataRegistry.get_table("population").get("ages", []):
		if l.age_days >= int(a["from_day"]):
			scale = {"baby": 0.5, "child": 0.72, "adult": 1.0, "elder": 0.95}.get(a["id"], 1.0)
	return scale


func _process(delta: float) -> void:
	_time += delta
	_frame += 1
	var cam := get_viewport().get_camera_3d()
	var lod: Dictionary = DataRegistry.get_table("graphics").get("lod", {})
	var far := float(lod.get("anim_far", 40))
	var hide := float(lod.get("hide_far", 160))
	var skip := int(lod.get("anim_skip", 4))
	for l in colony.lutins:
		var m: LutinModel = _models.get(l.id)
		if m == null:
			continue
		# 1.5 : niveau de détail selon la distance à la caméra (loin = animé moins souvent, très loin = caché)
		var dist := cam.global_position.distance_to(l.pos) if cam != null else 0.0
		if dist > hide and l.id != selected_id:
			m.visible = false
			continue
		if dist > far and (_frame + l.id) % skip != 0:
			m.position = l.pos + (Vector3(0, 0.92, 0) if l.horse >= 0 else Vector3.ZERO)
			continue
		var soldier := l.mobilized or l.job == "soldier" or l.unit_id >= 0  # en unité : uniforme de la faction
		var cmd := Soldiering.is_commander(l)
		var job_view := ("militia" if soldier else l.job) + ":" + l.age_stage() + (":cmd" if cmd else "")
		if _jobs[l.id] != job_view:
			m.commander = cmd
			m.build(job_view.split(":")[0], _age_scale(l))
			_jobs[l.id] = job_view
		m.visible = WorldView.shown(l.pos.y)  # curseur d'étage : caché au-dessus de la coupe
		var target := l.pos
		var dir := target - m.position
		dir.y = 0.0
		if dir.length() > 0.01:
			m.rotation.y = lerp_angle(m.rotation.y, atan2(-dir.x, -dir.z), minf(1.0, delta * 10.0))
		if l.horse >= 0:
			target += Vector3(0, 0.92, 0)  # en selle
		elif l.state == Lutin.State.SLEEP and l.cell == l.home:
			target += _bed_offset(l)  # 1.6.1 : couché sur son lit (à deux : côte à côte)
		m.position = m.position.lerp(target, minf(1.0, delta * 12.0))
		var walking := l.state == Lutin.State.WALK
		var working := l.state == Lutin.State.WORK
		m.show_tool(working)
		m.animate(_time + l.id, walking, l.state == Lutin.State.SLEEP, working)
		var armed := l.weapon != "" and soldier and l.state != Lutin.State.SLEEP
		m.set_weapon(l.weapon if armed else "")
		m.set_armor(l.armor if soldier else "")  # 1.5 : armure visible
		if armed:
			m.pose_weapon("march" if walking else "ready", delta)  # marche : à l'épaule ; arrêt : en joue / pique
		_sleep_label(l, m)
		_scout_tent(l)
		_group_ring(l, m)
		if l.id == selected_id:
			_marker.visible = true
			_marker.position = m.position + Vector3(0, 0.05, 0)


## Lutin le plus proche du point touché à l'écran (dans un rayon de 60 px).
func pick(cam: Camera3D, screen: Vector2) -> Lutin:
	var best: Lutin = null
	var best_d := 60.0
	for l in colony.lutins:
		var p := l.pos + Vector3(0, 0.5, 0)
		if cam.is_position_behind(p) or not WorldView.shown(l.pos.y):
			continue
		var d := cam.unproject_position(p).distance_to(screen)
		if d < best_d:
			best_d = d
			best = l
	selected_id = best.id if best else -1
	_marker.visible = best != null
	return best


## Petits « zZz » qui montent au-dessus d'un lutin endormi.
func _sleep_label(l: Lutin, m: LutinModel) -> void:
	var asleep := l.state == Lutin.State.SLEEP and m.visible
	var z: Label3D = _zzz.get(l.id)
	if not asleep:
		if z != null:
			z.visible = false
		return
	if z == null:
		z = Label3D.new()
		z.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		z.no_depth_test = false
		z.font_size = 48
		z.pixel_size = 0.006
		z.outline_size = 10
		z.modulate = Color("dfe8ff")
		z.outline_modulate = Color(0.1, 0.1, 0.2, 0.9)
		add_child(z)
		_zzz[l.id] = z
	z.visible = true
	var t := fmod(_time * 0.8 + l.id * 0.37, 1.0)
	z.text = ["z", "zZ", "zZz", "zZzZ"][int(t * 4.0) % 4]
	z.position = m.position + Vector3(0.15, 1.05 + t * 0.35, 0)
	z.modulate.a = 1.0 - t * 0.6


var _tents: Dictionary = {}  # id lutin -> petite tente d'éclaireur (la nuit)


func _scout_tent(l: Lutin) -> void:
	var camp: bool = l.order.has("camp")
	var t: Node3D = _tents.get(l.id)
	if not camp:
		if t != null:
			t.queue_free()
			_tents.erase(l.id)
		return
	if t == null:
		t = MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(1.0, 0.8, 1.2)
		t.mesh = pm
		t.material_override = LutinModel.mat("7a6a4a", 0.95)
		t.position = Vector3(l.order["camp"]) + Vector3(1.2, 0.4, 0.5)
		add_child(t)
		_tents[l.id] = t


## Anneau bleu sous un lutin choisi en groupe (cadre de sélection).
func _group_ring(l: Lutin, m: Node3D) -> void:
	var r: MeshInstance3D = _rings.get(l.id)
	if not group_ids.has(l.id):
		if r != null:
			r.visible = false
		return
	if r == null:
		r = MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.34
		t.outer_radius = 0.42
		r.mesh = t
		r.material_override = LutinModel.mat("5a9aff", 0.4, 0.0, 1.5)
		add_child(r)
		_rings[l.id] = r
	r.visible = m.visible
	r.position = m.position + Vector3(0, 0.05, 0)


## Décalage d'un lutin couché dans son lit : hauteur du matelas (data : sleep_height), et à deux côte à côte.
func _bed_offset(l: Lutin) -> Vector3:
	var s: Dictionary = _structures.at(l.home) if _structures != null else {}
	var h := float(Structures.def(str(s.get("kind", ""))).get("sleep_height", 0.3))
	var side := 0.0
	for o in colony.lutins:
		if o != l and o.home == l.home and o.state == Lutin.State.SLEEP:
			side = 0.2 if l.id < o.id else -0.2
			break
	return Vector3(side, h, 0)
