class_name StructureModels
extends RefCounted
## Échelles et décors (1.6) en low poly texturé : échelle contre un mur (sa hauteur suit le mur), décor mural
## (boucliers, tableaux), détails de façade (corniche, moulure, bandeau, poutre apparente, console, pilastre,
## appui de fenêtre, volets, redents). Origine = centre de la case ; le mur est côté +Z (comme la torche murale).
## Les détails de façade font toute la largeur de la case : posés côte à côte, ils forment une ligne continue.

const K = preload("res://src/view/model_kit.gd")


static func build(kind: String) -> Node3D:
	var r := Node3D.new()
	match kind:
		"ladder":
			ladder(r, [0, 1])
		"shield_round", "shield_heater", "shield_crossed":
			_shield(r, kind)
		"painting_landscape", "painting_portrait", "painting_ship", "painting_castle", "painting_still_life":
			_painting(r, kind.substr(9))
		"roof_finial", "weathervane", "stork_nest", "roof_flag", "dovecote", "roof_lantern":
			_roof(r, kind)
		"cornice", "molding", "ledge", "beam_trim", "corbel", "pilaster", "window_sill", "shutters", "crow_steps":
			_facade(r, kind)
		_:
			r.free()
			return null
	return r


## Échelle : deux montants et des barreaux tous les 30 cm, de `lad[0]` cases sous la case de pose jusqu'à
## `lad[1]` cases au-dessus (et un peu plus haut, pour se tenir en sortant).
static func ladder(r: Node3D, lad: Array) -> void:
	var down := int(lad[0]) if lad.size() > 0 else 0
	var up := int(lad[1]) if lad.size() > 1 else 1
	var y0 := -float(down)
	var y1 := float(up) + 0.6
	var h := y1 - y0
	var wood := K.tex("wood_side", "c8a070")
	for sx: float in [-0.24, 0.24]:
		K.box(r, Vector3(0.07, h, 0.07), wood, Vector3(sx, y0 + h / 2.0, 0.4), Vector3(-0.06, 0, 0))
	var n := int(h / 0.3)
	for i in n:
		var y := y0 + 0.2 + i * 0.3
		K.cyl(
			r,
			0.025,
			0.025,
			0.5,
			K.tex("plank", "b89060"),
			Vector3(0, y, 0.4 - (y - y0) * 0.004),
			Vector3(0, 0, PI / 2.0),
			6
		)
	for sx: float in [-0.24, 0.24]:  # pattes de fixation au mur
		K.box(r, Vector3(0.06, 0.05, 0.12), K.col("3a3a40", 0.5, 0.6), Vector3(sx, y1 - 0.7, 0.46))


## Boucliers muraux : rond (planches, umbo et cerclage de fer), écu aux couleurs du village, ou écu sur deux
## épées croisées.
static func _shield(r: Node3D, kind: String) -> void:
	var f: Faction = Faction.current if Faction.current != null else Faction.new()
	var c1 := K.col(f.color1, 0.7)
	var c2 := K.col(f.color2, 0.7)
	var iron := K.col("4a4a52", 0.45, 0.7)
	var p := Vector3(0, 1.3, 0.44)
	if kind == "shield_crossed":
		for sd: float in [-1.0, 1.0]:
			K.box(
				r,
				Vector3(0.05, 0.95, 0.02),
				K.col("c8ccd4", 0.3, 0.8),
				p + Vector3(0, 0, 0.03),
				Vector3(0, 0, sd * 0.7)
			)
			K.box(r, Vector3(0.22, 0.04, 0.04), K.col("c49e54", 0.4, 0.7), p + Vector3(sd * 0.25, -0.24, 0.02))
	if kind == "shield_round":
		K.cyl(r, 0.34, 0.34, 0.05, K.tex("plank", "c09060"), p, Vector3(PI / 2.0, 0, 0), 16)
		K.cyl(r, 0.36, 0.36, 0.03, iron, p + Vector3(0, 0, 0.01), Vector3(PI / 2.0, 0, 0), 16)
		K.cyl(r, 0.33, 0.33, 0.06, K.tex("plank", "c09060"), p - Vector3(0, 0, 0.01), Vector3(PI / 2.0, 0, 0), 16)
		for i in 2:  # bandes peintes
			K.box(r, Vector3(0.62 if i == 0 else 0.12, 0.12 if i == 0 else 0.62, 0.065), c1, p - Vector3(0, 0, 0.012))
		K.ball(r, 0.08, iron, p - Vector3(0, 0, 0.04), Vector3(1, 1, 0.6))
		return
	K.box(r, Vector3(0.5, 0.36, 0.05), c1, p + Vector3(0, 0.08, -0.01))  # écu : haut droit, pointe en bas
	K.cyl(r, 0.25, 0.25, 0.05, c1, p + Vector3(0, -0.1, -0.01), Vector3(PI / 2.0, 0, 0), 12)
	K.box(r, Vector3(0.5, 0.08, 0.06), c2, p + Vector3(0, 0.06, -0.02))  # fasce
	K.box(r, Vector3(0.08, 0.5, 0.06), c2, p + Vector3(0, -0.04, -0.02))
	K.box(r, Vector3(0.54, 0.04, 0.06), iron, p + Vector3(0, 0.27, -0.01))


## Tableau : toile peinte (assets/textures/paintings) dans un cadre doré mouluré.
static func _painting(r: Node3D, name: String) -> void:
	var p := Vector3(0, 1.35, 0.45)
	var gold := K.col("b8902e", 0.35, 0.7)
	for e: Array in [
		[Vector3(0.82, 0.06, 0.06), Vector3(0, 0.31, 0)], [Vector3(0.82, 0.06, 0.06), Vector3(0, -0.31, 0)]
	]:
		K.box(r, e[0], gold, p + e[1])
	for sx: float in [-0.38, 0.38]:
		K.box(r, Vector3(0.06, 0.68, 0.06), gold, p + Vector3(sx, 0, 0))
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.7, 0.56)
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/paintings/%s.png" % name)
	m.roughness = 0.85
	q.material_override = m
	q.position = p - Vector3(0, 0, 0.01)
	q.rotation.y = PI
	r.add_child(q)
	K.box(r, Vector3(0.74, 0.6, 0.02), K.col("3a2a20"), p + Vector3(0, 0, 0.02))


## Détails de façade (pleine largeur de case, collés au mur).
static func _facade(r: Node3D, kind: String) -> void:
	var stone := K.tex("cut_stone")
	var wood := K.tex("beam")
	var z := 0.5
	match kind:
		"cornice":  # corniche : trois ressauts qui avancent vers le haut
			for i in 3:
				K.box(
					r,
					Vector3(1.0, 0.07, 0.06 + i * 0.07),
					stone,
					Vector3(0, 0.8 + i * 0.07, z - (0.06 + i * 0.07) / 2.0)
				)
		"molding":  # moulure en bois à mi-hauteur
			K.box(r, Vector3(1.0, 0.08, 0.05), K.tex("plank", "a07850"), Vector3(0, 0.5, z - 0.025))
			K.box(r, Vector3(1.0, 0.03, 0.08), K.tex("plank", "8a6440"), Vector3(0, 0.555, z - 0.04))
		"ledge":  # bandeau de pierre au pied du mur
			K.box(r, Vector3(1.0, 0.16, 0.14), stone, Vector3(0, 0.08, z - 0.07))
			K.box(r, Vector3(1.0, 0.04, 0.18), stone, Vector3(0, 0.18, z - 0.09))
		"beam_trim":  # poutre apparente
			K.box(r, Vector3(1.0, 0.16, 0.1), wood, Vector3(0, 0.45, z - 0.05))
			for sx: float in [-0.3, 0.3]:
				K.ball(r, 0.025, K.col("2a2a30", 0.5, 0.6), Vector3(sx, 0.45, z - 0.11))
		"corbel":  # console en pierre (sous un balcon ou un toit)
			for i in 3:
				K.box(
					r, Vector3(0.3, 0.12, 0.1 + i * 0.1), stone, Vector3(0, 0.62 + i * 0.12, z - (0.1 + i * 0.1) / 2.0)
				)
		"pilaster":  # pilastre : colonne plate avec base et chapiteau
			K.box(r, Vector3(0.3, 1.0, 0.08), stone, Vector3(0, 0.5, z - 0.04))
			for y: float in [0.05, 0.95]:
				K.box(r, Vector3(0.4, 0.1, 0.14), stone, Vector3(0, y, z - 0.07))
		"window_sill":  # appui de fenêtre avec larmier
			K.box(r, Vector3(0.9, 0.08, 0.18), stone, Vector3(0, 0.04, z - 0.09))
			K.box(r, Vector3(0.8, 0.12, 0.06), stone, Vector3(0, -0.06, z - 0.03))
		"shutters":  # volets ouverts de part et d'autre de la fenêtre
			for sd: float in [-1.0, 1.0]:
				K.box(r, Vector3(0.42, 0.92, 0.05), K.tex("plank", "5a8a6a"), Vector3(sd * 0.71, 0.5, z - 0.03))
				for y: float in [0.2, 0.8]:
					K.box(r, Vector3(0.4, 0.05, 0.02), K.col("2a2a30", 0.5, 0.6), Vector3(sd * 0.71, y, z - 0.06))
		"crow_steps":  # redents : marches de pierre en escalier sur le haut d'un pignon
			for i in 3:
				K.box(r, Vector3(1.0 - i * 0.3, 0.2, 0.12), stone, Vector3(-i * 0.15, 0.1 + i * 0.2, z - 0.06))


## Décors de toit, posés sur le bloc du faîte (ou une pente) : épi de faîtage, girouette au coq, nid de cigogne
## (avec la cigogne), fanion aux couleurs du village, pigeonnier sur pied, lanterne de faîtage (lumière la nuit).
static func _roof(r: Node3D, kind: String) -> void:
	var iron := K.col("2e2e34", 0.45, 0.7)
	var wood := K.tex("beam")
	var gold := K.col("c49e54", 0.35, 0.8)
	match kind:
		"roof_finial":
			K.cyl(r, 0.06, 0.12, 0.25, iron, Vector3(0, 0.12, 0), Vector3.ZERO, 8)
			K.ball(r, 0.1, iron, Vector3(0, 0.32, 0))
			K.cyl(r, 0.0, 0.05, 0.4, iron, Vector3(0, 0.6, 0), Vector3.ZERO, 6)
			for sd: float in [-1.0, 1.0]:
				K.box(r, Vector3(0.22, 0.03, 0.03), iron, Vector3(sd * 0.07, 0.48, 0), Vector3(0, 0, sd * 0.5))
		"weathervane":
			K.cyl(r, 0.03, 0.03, 1.0, iron, Vector3(0, 0.5, 0), Vector3.ZERO, 6)
			K.box(r, Vector3(0.3, 0.02, 0.02), iron, Vector3(0, 0.7, 0))
			K.box(r, Vector3(0.02, 0.02, 0.3), iron, Vector3(0, 0.7, 0))
			K.box(r, Vector3(0.3, 0.16, 0.02), gold, Vector3(0.02, 1.05, 0))  # coq
			K.box(r, Vector3(0.08, 0.14, 0.02), gold, Vector3(0.14, 1.16, 0))
			K.box(r, Vector3(0.12, 0.16, 0.02), gold, Vector3(-0.15, 1.12, 0), Vector3(0, 0, 0.5))
			K.box(r, Vector3(0.36, 0.03, 0.03), iron, Vector3(0, 0.92, 0))
		"stork_nest":
			K.cyl(r, 0.42, 0.34, 0.22, K.tex("straw", "a08860"), Vector3(0, 0.11, 0), Vector3.ZERO, 10)
			K.cyl(r, 0.3, 0.3, 0.05, K.col("4a3a28"), Vector3(0, 0.21, 0), Vector3.ZERO, 10)
			K.ball(r, 0.14, K.col("f2f0ea"), Vector3(0, 0.42, 0), Vector3(0.9, 0.9, 1.4))  # cigogne
			K.ball(r, 0.07, K.col("f2f0ea"), Vector3(0, 0.66, 0.12))
			K.cyl(r, 0.0, 0.025, 0.22, K.col("d84a2a"), Vector3(0, 0.66, 0.28), Vector3(PI / 2.0, 0, 0), 5)
			K.box(r, Vector3(0.26, 0.04, 0.3), K.col("1a1a1e"), Vector3(0, 0.46, -0.08))
		"roof_flag":
			var f: Faction = Faction.current if Faction.current != null else Faction.new()
			K.cyl(r, 0.025, 0.03, 1.6, wood, Vector3(0, 0.8, 0), Vector3.ZERO, 6)
			K.ball(r, 0.05, gold, Vector3(0, 1.62, 0))
			K.box(r, Vector3(0.55, 0.34, 0.02), K.col(f.color1, 0.8), Vector3(0.29, 1.38, 0))
			K.box(r, Vector3(0.55, 0.08, 0.025), K.col(f.color2, 0.8), Vector3(0.29, 1.38, 0))
		"dovecote":
			K.cyl(r, 0.05, 0.06, 0.9, wood, Vector3(0, 0.45, 0), Vector3.ZERO, 6)
			K.box(r, Vector3(0.5, 0.4, 0.5), K.tex("plank", "d8c8a8"), Vector3(0, 1.1, 0))
			K.prism(r, Vector3(0.66, 0.3, 0.66), K.tex("roof_tile"), Vector3(0, 1.45, 0))
			for z: float in [-0.255, 0.255]:
				K.cyl(r, 0.07, 0.07, 0.02, K.col("1a1612"), Vector3(0, 1.12, z), Vector3(PI / 2.0, 0, 0), 8)
			K.ball(r, 0.07, K.col("b8bcc4"), Vector3(0.12, 1.36, -0.22), Vector3(1.2, 0.8, 1.0))
		"roof_lantern":
			K.cyl(r, 0.04, 0.05, 0.5, iron, Vector3(0, 0.25, 0), Vector3.ZERO, 6)
			K.box(r, Vector3(0.24, 0.03, 0.24), iron, Vector3(0, 0.52, 0))
			K.box(r, Vector3(0.18, 0.26, 0.18), K.col("ffd890", 0.6, 0.0, 3.0), Vector3(0, 0.67, 0))
			K.cyl(r, 0.0, 0.17, 0.16, iron, Vector3(0, 0.88, 0), Vector3.ZERO, 4)
			K.light(r, Vector3(0, 0.7, 0), 0.9, 6.0)
