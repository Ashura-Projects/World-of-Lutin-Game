class_name ShipsView
extends Node3D
## Navires dans le monde (1.5) : un modèle par navire (reconstruit quand le chantier avance), cap et position
## lissés, léger roulis sur l'eau, pavillon (noir pour les pirates), boulets en vol, sélection au doigt.

var ships: Ships
var _nodes: Dictionary = {}  # id -> Node3D
var _keys: Dictionary = {}  # id -> clé du modèle (plan + avancement), pour savoir quand le refaire
var _balls: MultiMeshInstance3D
var _fish: MultiMeshInstance3D  # poissons qui sautent au-dessus des bancs
var _t: float = 0.0
var selected_id: int = -1


func bind(s: Ships) -> void:
	ships = s
	s.ship_added.connect(func(_id: int) -> void: _sync())
	s.ship_removed.connect(
		func(id: int) -> void:
			if _nodes.has(id):
				_nodes[id].queue_free()
				_nodes.erase(id)
				_keys.erase(id)
	)
	s.changed.connect(_sync)
	_balls = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.32
	sm.radial_segments = 8
	sm.rings = 4
	mm.mesh = sm
	_balls.multimesh = mm
	_balls.material_override = LutinModel.mat("1e1e22", 0.4, 0.6)
	add_child(_balls)
	_fish = MultiMeshInstance3D.new()
	var fm := MultiMesh.new()
	fm.transform_format = MultiMesh.TRANSFORM_3D
	fm.use_colors = true
	var fb := SphereMesh.new()
	fb.radius = 0.12
	fb.height = 0.24
	fb.radial_segments = 6
	fb.rings = 3
	fm.mesh = fb
	_fish.multimesh = fm
	var fmat := StandardMaterial3D.new()
	fmat.vertex_color_use_as_albedo = true
	fmat.metallic = 0.5
	fmat.roughness = 0.3
	_fish.material_override = fmat
	add_child(_fish)
	_sync()


static func model_key(sh: Dictionary) -> String:
	var bucket := (
		10 if sh["state"] != "building" else int(float(sh["progress"]) / maxf(1.0, float(sh["work_total"])) * 10.0)
	)
	return "%s|%d|%s" % [JSON.stringify(sh["design"]), bucket, sh["owner"]]


func _sync() -> void:
	for sh: Dictionary in ships.ships.values():
		var key := model_key(sh)
		if _keys.get(sh["id"], "") == key:
			continue
		if _nodes.has(sh["id"]):
			_nodes[sh["id"]].queue_free()
		var prog := 1.0 if sh["state"] != "building" else float(sh["progress"]) / maxf(1.0, float(sh["work_total"]))
		var n: Node3D
		if Rowboats.is_boat(sh):
			n = RowboatModel.build()
		else:
			n = ShipModel.build(sh["design"], {"progress": maxf(0.05, prog)})
			_flag(n, sh)
		n.position = sh["pos"] - Vector3(0, 0.7, 0)
		n.rotation.y = float(sh["yaw"])
		add_child(n)
		_nodes[sh["id"]] = n
		_keys[sh["id"]] = key


## Pavillon en haut du grand mât : couleurs de la faction, noir pour les pirates, blanc pour les marchands.
func _flag(n: Node3D, sh: Dictionary) -> void:
	var d: Dictionary = sh["design"]
	var col := "1a1a1a" if sh["owner"] == "pirate" else ("f0ece0" if sh["owner"] == "merchant" else "2c4a96")
	if sh["owner"] == "player" and Faction.current != null:
		col = Faction.current.color1
	var f := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.04, 0.6, 0.9)
	f.mesh = b
	f.material_override = LutinModel.mat(col, 0.9)
	var main := int(d["masts"]) / 2
	f.position = Vector3(0, ShipDesign.deck_y(d) + ShipDesign.mast_height(d) + 0.3, ShipDesign.mast_z(d, main) + 0.45)
	n.add_child(f)
	if sh["owner"] == "pirate":  # tête de mort
		var sk := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(0.05, 0.22, 0.22)
		sk.mesh = sb
		sk.material_override = LutinModel.mat("f0ece0", 0.8)
		sk.position = f.position
		n.add_child(sk)


func _process(delta: float) -> void:
	if ships == null:
		return
	_t += delta
	for sh: Dictionary in ships.ships.values():
		var n: Node3D = _nodes.get(sh["id"])
		if n == null:
			continue
		var target: Vector3 = sh["pos"] - Vector3(0, 0.7, 0)
		target.y += sin(_t * 1.3 + sh["id"]) * 0.06
		n.position = n.position.lerp(target, minf(1.0, delta * 6.0))
		n.rotation.y = lerp_angle(n.rotation.y, float(sh["yaw"]), minf(1.0, delta * 4.0))
		n.rotation.z = sin(_t * 0.9 + sh["id"]) * 0.025  # roulis
		n.visible = WorldView.shown(target.y)
	_draw_fish()
	var mm := _balls.multimesh
	mm.instance_count = ships.shots.size()
	for i in ships.shots.size():
		var s: Dictionary = ships.shots[i]
		var f := clampf(float(s["t"]) / maxf(0.01, float(s["dur"])), 0.0, 1.0)
		var a: Vector3 = s["from"]
		var b: Vector3 = s["to"]
		var p := a.lerp(b, f) + Vector3(0, sin(f * PI) * 2.0, 0)
		mm.set_instance_transform(i, Transform3D(Basis(), p))


## Bancs de poissons : quelques poissons qui tournent et sautent hors de l'eau (couleur selon l'espèce).
func _draw_fish() -> void:
	var fm := _fish.multimesh
	var list: Array = ships.fish.schools.filter(func(s: Dictionary) -> bool: return int(s["stock"]) > 0)
	fm.instance_count = list.size() * 5
	var kinds: Dictionary = FishSchools.cfg().get("kinds", {})
	for i in list.size():
		var s: Dictionary = list[i]
		var c: Vector2i = s["col"]
		var wy := ships.nav.water_y(c)
		var col := Color(str(kinds.get(s["kind"], {}).get("color", "c8d4dc")))
		for k in 5:
			var a: float = _t * 0.8 + k * TAU / 5.0 + float(s["id"])
			var jump := maxf(0.0, sin(_t * 2.3 + k * 1.7 + float(s["id"]))) * 0.6
			var p := Vector3(c.x + 0.5 + cos(a) * 1.6, wy + 0.85 + jump, c.y + 0.5 + sin(a) * 1.6)
			var b := Basis(Vector3.UP, -a).scaled(Vector3(0.6, 0.6, 1.6))
			fm.set_instance_transform(i * 5 + k, Transform3D(b, p))
			fm.set_instance_color(i * 5 + k, col)


## Navire touché à l'écran (le plus proche de son centre, dans un rayon qui dépend de sa taille), ou {}.
func pick(cam: Camera3D, screen: Vector2) -> Dictionary:
	var best := {}
	var bd := INF
	for sh: Dictionary in ships.ships.values():
		var p: Vector3 = sh["pos"] + Vector3(0, 1.0, 0)
		if cam.is_position_behind(p):
			continue
		var d := cam.unproject_position(p).distance_to(screen)
		var reach := 60.0 + float(sh["design"]["length"]) * 4.0
		if d < reach and d < bd:
			bd = d
			best = sh
	return best
