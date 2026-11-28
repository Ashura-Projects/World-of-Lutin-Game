class_name HarborModels
extends RefCounted
## Port et marine (1.5.1) en low poly texturé, dans le style des ateliers : chantier naval (cale, coque en
## membrures, portique et palan), capitainerie (pierre et colombages, toit de tuiles, ancre, fanion), voilerie
## (auvent, table de coupe, voile suspendue, rouleaux de toile), corderie (rouet à crochets, chevalets, torons
## tendus, chariot), bitte d'amarrage, grue de quai à roue de carrier. Origine = centre de la case du coin ;
## avant = -Z (côté de l'eau).

const K = preload("res://src/view/model_kit.gd")
const ROPE := "b8a070"
const IRON := "4a4a52"
const CANVAS := "eee6d2"


static func build(kind: String) -> Node3D:
	var r := Node3D.new()
	match kind:
		"shipyard":
			_shipyard(r)
		"harbor_office":
			_harbor_office(r)
		"sail_loft":
			_sail_loft(r)
		"ropewalk":
			_ropewalk(r)
		"bollard":
			_bollard(r, Vector3.ZERO)
		"dock_crane":
			_crane(r)
		"chart_table":
			_chart_table(r)
		"captain_desk":
			_captain_desk(r)
		_:
			r.free()
			return null
	return r


## Chantier naval (3 × 2) : cale en planches sur traverses, quille et membrures d'une coque en chantier, étrave et
## étambot, portique de poutres avec palan, planches empilées, chevalet, tonneau de goudron, lanterne.
static func _shipyard(r: Node3D) -> void:
	var c := Vector3(1.0, 0, 0.5)
	var beam := K.tex("beam")
	var wood := K.tex("wood_side")
	var plank := K.tex("plank")
	for i in 4:  # traverses sous la cale
		K.box(r, Vector3(0.14, 0.12, 2.0), beam, c + Vector3(-1.2 + i * 0.8, 0.06, 0))
	K.box(r, Vector3(2.9, 0.08, 1.7), plank, c + Vector3(0, 0.16, 0.05))
	K.box(r, Vector3(2.5, 0.12, 0.14), wood, c + Vector3(0, 0.3, -0.05))  # quille
	for i in 6:  # membrures en V évasé
		var x := -1.0 + i * 0.4
		var h := 0.75 - absf(x) * 0.25
		for sd: float in [-1.0, 1.0]:
			K.box(
				r,
				Vector3(0.07, h, 0.07),
				wood,
				c + Vector3(x, 0.3 + h / 2.0, -0.05 + sd * 0.22),
				Vector3(sd * 0.5, 0, 0)
			)
		K.box(r, Vector3(0.06, 0.06, 0.62 - absf(x) * 0.12), wood, c + Vector3(x, 0.25 + h, -0.05))
	for sd: float in [-1.0, 1.0]:  # premières virures (bordages) sur un flanc
		K.box(
			r, Vector3(1.9, 0.06, 0.04), plank, c + Vector3(-0.15, 0.48 + (sd + 1.0) * 0.12, -0.36), Vector3(0.45, 0, 0)
		)
	K.box(r, Vector3(0.1, 1.0, 0.1), wood, c + Vector3(1.32, 0.75, -0.05), Vector3(0, 0, -0.4))  # étrave
	K.box(r, Vector3(0.1, 0.8, 0.1), wood, c + Vector3(-1.3, 0.65, -0.05), Vector3(0, 0, 0.15))  # étambot
	for x: float in [-1.4, 1.4]:  # portique : deux chevalets en A et une poutre faîtière
		for sd: float in [-1.0, 1.0]:
			K.box(r, Vector3(0.12, 2.85, 0.12), beam, c + Vector3(x, 1.4, sd * 0.55), Vector3(sd * 0.2, 0, 0))
		K.box(r, Vector3(0.1, 0.1, 1.0), beam, c + Vector3(x, 1.0, 0))
	K.box(r, Vector3(3.0, 0.14, 0.14), beam, c + Vector3(0, 2.8, 0))
	K.box(r, Vector3(0.14, 0.2, 0.1), wood, c + Vector3(0.3, 2.62, 0))  # poulie
	K.cyl(r, 0.015, 0.015, 1.5, K.col(ROPE), c + Vector3(0.3, 1.8, 0))
	K.box(r, Vector3(0.9, 0.08, 0.22), plank, c + Vector3(0.3, 1.05, 0), Vector3(0, 0, 0.15))  # bordé au palan
	for i in 5:  # planches empilées au fond
		K.box(
			r, Vector3(1.3, 0.05, 0.22), plank, c + Vector3(-0.55, 0.22 + i * 0.05, 0.75), Vector3(0, (i % 2) * 0.05, 0)
		)
	K.legs(r, 0.5, 0.3, 0.45, wood, c + Vector3(0.85, 0.2, 0.78), 0.06)  # chevalet de sciage
	K.box(r, Vector3(0.6, 0.06, 0.34), plank, c + Vector3(0.85, 0.68, 0.78))
	K.cyl(r, 0.2, 0.22, 0.5, K.tex("plank", "6a5a4a"), c + Vector3(1.25, 0.45, 0.75), Vector3.ZERO, 10)  # goudron
	K.cyl(r, 0.18, 0.18, 0.03, K.col("1a1612", 0.4), c + Vector3(1.25, 0.71, 0.75), Vector3.ZERO, 10)
	K.box(r, Vector3(0.08, 1.5, 0.08), beam, c + Vector3(-1.4, 0.75, 0.78))
	_lantern(r, c + Vector3(-1.4, 1.55, 0.78))


## Capitainerie (2 × 2) : rez-de-chaussée en pierre taillée, étage à colombages et fenêtres, toit de tuiles,
## porte avec enseigne à l'ancre, lanterne, mât et fanion bleu, caisses et tonneau devant.
static func _harbor_office(r: Node3D) -> void:
	var c := Vector3(0.5, 0, 0.5)
	var beam := K.tex("beam")
	K.box(r, Vector3(1.9, 1.1, 1.9), K.tex("cut_stone"), c + Vector3(0, 0.55, 0.05))
	K.box(r, Vector3(2.0, 0.85, 2.0), K.tex("plank", "e8dcc4"), c + Vector3(0, 1.52, 0.05))
	for sx: float in [-1.0, 1.0]:  # colombages : poteaux d'angle, sablières, croix de Saint-André en façade
		for sz: float in [-1.0, 1.0]:
			K.box(r, Vector3(0.1, 0.9, 0.1), beam, c + Vector3(sx * 0.97, 1.52, 0.05 + sz * 0.97))
	for y: float in [1.12, 1.92]:
		K.box(r, Vector3(2.06, 0.08, 2.06), beam, c + Vector3(0, y, 0.05))
	for sd: float in [-1.0, 1.0]:
		K.box(r, Vector3(0.06, 0.95, 0.06), beam, c + Vector3(-0.55, 1.52, -0.96), Vector3(0, 0, sd * 0.6))
	K.prism(r, Vector3(2.4, 0.95, 2.4), K.tex("brick", "c87058"), c + Vector3(0, 2.42, 0.05))  # toit de tuiles
	K.box(r, Vector3(0.12, 0.08, 2.5), beam, c + Vector3(0, 2.9, 0.05))
	var glass := K.col("9ccbe0", 0.1, 0.2, 0.3)
	for p: Array in [
		[Vector3(0.4, 1.55, -0.97), 0.0], [Vector3(0.98, 1.55, 0.05), PI / 2.0], [Vector3(-0.98, 1.55, 0.3), PI / 2.0]
	]:
		K.box(r, Vector3(0.44, 0.38, 0.04), glass, c + p[0], Vector3(0, p[1], 0))
		K.box(r, Vector3(0.52, 0.06, 0.07), beam, c + p[0] + Vector3(0, -0.22, 0), Vector3(0, p[1], 0))
		K.box(r, Vector3(0.04, 0.38, 0.06), beam, c + p[0], Vector3(0, p[1], 0))
	K.box(r, Vector3(0.5, 0.85, 0.06), K.tex("plank", "8a6440"), c + Vector3(-0.35, 0.43, -0.92))  # porte
	K.box(r, Vector3(0.62, 0.1, 0.1), beam, c + Vector3(-0.35, 0.9, -0.93))
	K.ball(r, 0.03, K.col("c49e54", 0.4, 0.8), c + Vector3(-0.18, 0.45, -0.97))
	K.box(r, Vector3(0.05, 0.05, 0.4), K.col(IRON, 0.5, 0.6), c + Vector3(0.25, 1.0, -1.1))  # potence de l'enseigne
	K.box(r, Vector3(0.36, 0.3, 0.04), K.tex("plank"), c + Vector3(0.25, 0.8, -1.25))
	_anchor(r, c + Vector3(0.25, 0.8, -1.28), 0.22)
	_lantern(r, c + Vector3(-0.75, 0.95, -1.02))
	K.cyl(r, 0.03, 0.04, 1.6, K.tex("wood_side"), c + Vector3(0.75, 3.0, 0.6))  # mât et fanion
	K.box(r, Vector3(0.5, 0.3, 0.02), K.col("2c4a96"), c + Vector3(1.0, 3.6, 0.6))
	K.box(r, Vector3(0.34, 0.34, 0.34), K.tex("plank"), c + Vector3(0.6, 0.17, -1.2))  # caisses et tonneau
	K.box(r, Vector3(0.26, 0.26, 0.26), K.tex("plank", "c8a878"), c + Vector3(0.65, 0.47, -1.2), Vector3(0, 0.4, 0))
	K.cyl(r, 0.16, 0.18, 0.42, K.tex("plank", "9a7050"), c + Vector3(0.95, 0.21, -1.15), Vector3.ZERO, 10)


## Voilerie (2 × 1) : auvent sur poteaux, table de coupe et toile étalée, voile triangulaire pendue à sa vergue,
## rouleaux de toile, banc, aiguilles et ciseaux, bobine de fil.
static func _sail_loft(r: Node3D) -> void:
	var c := Vector3(0.5, 0, 0.0)
	var beam := K.tex("beam")
	var canvas := K.col(CANVAS, 0.95)
	for sx: float in [-0.9, 0.9]:
		for sz: float in [-0.42, 0.42]:
			K.box(r, Vector3(0.1, 1.9 if sz > 0 else 1.6, 0.1), beam, c + Vector3(sx, 0.95 if sz > 0 else 0.8, sz))
	K.box(r, Vector3(2.1, 0.07, 1.15), K.tex("plank", "b89870"), c + Vector3(0, 1.78, 0.0), Vector3(-0.25, 0, 0))
	K.box(r, Vector3(1.4, 0.06, 0.55), K.tex("plank"), c + Vector3(-0.15, 0.72, -0.1))  # table de coupe
	K.legs(r, 1.3, 0.5, 0.7, K.tex("wood_side"), c + Vector3(-0.15, 0, -0.1), 0.06)
	K.box(r, Vector3(1.3, 0.02, 0.6), canvas, c + Vector3(-0.15, 0.76, -0.12))
	for i in 3:  # coutures de la toile
		K.box(r, Vector3(0.015, 0.025, 0.58), K.col("b8ac90"), c + Vector3(-0.55 + i * 0.4, 0.775, -0.12))
	K.box(r, Vector3(0.18, 0.02, 0.04), K.col("9a9ea6", 0.4, 0.7), c + Vector3(0.25, 0.79, -0.25), Vector3(0, 0.5, 0))
	K.cyl(r, 0.04, 0.04, 0.08, K.col("c8b070"), c + Vector3(0.38, 0.81, 0.0))  # bobine de fil
	K.cyl(r, 0.02, 0.02, 1.7, K.tex("wood_side"), c + Vector3(0, 1.55, 0.3), Vector3(0, 0, PI / 2.0))  # vergue
	K.prism(r, Vector3(1.2, 1.15, 0.02), canvas, c + Vector3(-0.1, 0.95, 0.32), Vector3(0, 0, PI))  # voile pendue
	K.box(r, Vector3(0.02, 1.0, 0.02), K.col(ROPE), c + Vector3(0.52, 1.05, 0.32))
	for i in 3:  # rouleaux de toile
		K.cyl(
			r,
			0.1,
			0.1,
			0.7,
			canvas,
			c + Vector3(0.85, 0.1 + (i / 2) * 0.19, -0.2 + (i % 2) * 0.22),
			Vector3(PI / 2.0, 0, 0),
			8
		)
	K.box(r, Vector3(0.6, 0.06, 0.22), K.tex("plank"), c + Vector3(-0.2, 0.4, 0.3))  # banc
	K.legs(r, 0.55, 0.2, 0.38, K.tex("wood_side"), c + Vector3(-0.2, 0, 0.3), 0.05)


## Corderie (3 × 1) : rouet à manivelle et crochets, chevalets à chevilles, trois torons tendus qui se commettent
## en corde, chariot « toupie » lesté de pierres, bottes de chanvre, rouleaux de corde.
static func _ropewalk(r: Node3D) -> void:
	var c := Vector3(1.0, 0, 0.0)
	var beam := K.tex("beam")
	var wood := K.tex("wood_side")
	var rope := K.col(ROPE)
	for sz: float in [-0.3, 0.3]:  # bâti du rouet
		K.box(r, Vector3(0.12, 1.1, 0.12), beam, c + Vector3(-1.3, 0.55, sz))
	K.box(r, Vector3(0.12, 0.12, 0.8), beam, c + Vector3(-1.3, 1.05, 0))
	K.box(r, Vector3(0.1, 0.5, 0.7), K.tex("plank"), c + Vector3(-1.22, 0.75, 0))
	K.wheel(r, 0.32, 0.06, wood, c + Vector3(-1.42, 0.75, 0))  # roue et manivelle
	K.box(r, Vector3(0.06, 0.25, 0.05), K.col(IRON, 0.5, 0.6), c + Vector3(-1.48, 0.95, 0.12))
	for i in 3:  # crochets puis torons tendus jusqu'au chariot
		var z := -0.15 + i * 0.15
		K.box(r, Vector3(0.08, 0.03, 0.03), K.col(IRON, 0.5, 0.6), c + Vector3(-1.13, 0.75 + (i - 1) * 0.12, z * 0.6))
		K.cyl(r, 0.018, 0.018, 1.6, rope, c + Vector3(-0.3, 0.75 + (i - 1) * 0.04, z * 0.4), Vector3(0, 0, PI / 2.0), 6)
	K.cyl(r, 0.04, 0.04, 0.9, rope, c + Vector3(0.95, 0.74, 0), Vector3(0, 0, PI / 2.0), 6)  # corde commise
	for x: float in [-0.5, 0.35]:  # chevalets à chevilles
		K.box(r, Vector3(0.08, 0.85, 0.08), beam, c + Vector3(x, 0.42, 0))
		K.box(r, Vector3(0.08, 0.08, 0.6), beam, c + Vector3(x, 0.84, 0))
		for i in 3:
			K.box(r, Vector3(0.025, 0.1, 0.025), wood, c + Vector3(x, 0.9, -0.15 + i * 0.15))
	K.box(r, Vector3(0.5, 0.1, 0.5), K.tex("plank"), c + Vector3(1.35, 0.25, 0))  # chariot « toupie »
	for sz: float in [-0.22, 0.22]:
		K.wheel(r, 0.12, 0.04, wood, c + Vector3(1.35, 0.12, sz), true)
	K.cyl(r, 0.02, 0.12, 0.3, wood, c + Vector3(1.15, 0.74, 0), Vector3(0, 0, PI / 2.0), 8)
	K.box(r, Vector3(0.06, 0.5, 0.06), beam, c + Vector3(1.2, 0.5, 0))
	for i in 2:
		K.ball(r, 0.1, K.tex("cobble"), c + Vector3(1.45, 0.38, -0.12 + i * 0.24))
	for i in 2:  # bottes de chanvre
		K.cyl(
			r,
			0.12,
			0.12,
			0.6,
			K.tex("straw", "c8b878"),
			c + Vector3(-0.9, 0.12, -0.3 + i * 0.25),
			Vector3(0, 0, PI / 2.0),
			8
		)
	_coil(r, c + Vector3(0.0, 0, 0.3), 0.16)
	_coil(r, c + Vector3(0.0, 0.08, 0.3), 0.13)


## Bitte d'amarrage : dalle de pierre, fût en fer coiffé d'un champignon, aussière enroulée.
static func _bollard(r: Node3D, p: Vector3) -> void:
	K.box(r, Vector3(0.8, 0.12, 0.8), K.tex("cut_stone"), p + Vector3(0, 0.06, 0))
	var iron := K.col(IRON, 0.45, 0.7)
	K.cyl(r, 0.14, 0.17, 0.5, iron, p + Vector3(0, 0.37, 0), Vector3.ZERO, 10)
	K.cyl(r, 0.22, 0.16, 0.1, iron, p + Vector3(0, 0.66, 0), Vector3.ZERO, 10)
	K.ball(r, 0.12, iron, p + Vector3(0, 0.72, 0), Vector3(1.6, 0.5, 1.6))
	var t := TorusMesh.new()  # boucle d'aussière autour du fût
	t.inner_radius = 0.15
	t.outer_radius = 0.21
	t.rings = 12
	t.ring_segments = 5
	var mi := MeshInstance3D.new()
	mi.mesh = t
	mi.material_override = K.col(ROPE)
	mi.position = p + Vector3(0, 0.45, 0)
	mi.rotation = Vector3(0.25, 0, 0)
	r.add_child(mi)
	K.cyl(r, 0.03, 0.03, 0.5, K.col(ROPE), p + Vector3(0, 0.32, -0.42), Vector3(0.9, 0, 0), 6)
	_coil(r, p + Vector3(0.25, 0.12, 0.22), 0.11)


## Grue de quai (1 × 1) : socle de pierre, mât, flèche vers l'eau et jambe de force, roue de carrier,
## treuil, câble, crochet et charge (caisse et sac sur une palette).
static func _crane(r: Node3D) -> void:
	var beam := K.tex("beam")
	var wood := K.tex("wood_side")
	K.box(r, Vector3(0.95, 0.4, 0.95), K.tex("cobble"), Vector3(0, 0.2, 0))
	K.box(r, Vector3(0.18, 2.9, 0.18), beam, Vector3(0, 1.85, 0.1))
	K.box(r, Vector3(0.14, 1.9, 0.14), beam, Vector3(0, 2.7, -0.55), Vector3(-1.05, 0, 0))  # flèche
	K.box(r, Vector3(0.1, 1.1, 0.1), beam, Vector3(0, 2.0, -0.25), Vector3(-0.6, 0, 0))  # jambe de force
	var tip := Vector3(0, 3.05, -1.4)
	K.box(r, Vector3(0.16, 0.16, 0.12), wood, tip)  # poulie
	K.cyl(r, 0.015, 0.015, 1.7, K.col(ROPE), tip + Vector3(0, -0.85, 0), Vector3.ZERO, 5)
	K.box(r, Vector3(0.04, 0.16, 0.04), K.col(IRON, 0.5, 0.6), tip + Vector3(0, -1.75, 0))
	var load := tip + Vector3(0, -2.05, 0)
	K.box(r, Vector3(0.5, 0.05, 0.5), K.tex("plank"), load)
	K.box(r, Vector3(0.28, 0.28, 0.28), K.tex("plank", "c8a878"), load + Vector3(-0.08, 0.17, 0))
	K.ball(r, 0.13, K.col("c8b080"), load + Vector3(0.14, 0.15, 0.05), Vector3(1.0, 0.9, 0.8))
	for sd: float in [-1.0, 1.0]:  # cordes d'élingue
		K.box(r, Vector3(0.015, 0.3, 0.015), K.col(ROPE), load + Vector3(sd * 0.2, 0.17, 0), Vector3(0, 0, sd * 0.55))
	var t := TorusMesh.new()  # roue de carrier (le lutin y marche pour hisser)
	t.inner_radius = 0.6
	t.outer_radius = 0.68
	t.rings = 20
	t.ring_segments = 4
	var wheel := MeshInstance3D.new()
	wheel.mesh = t
	wheel.material_override = wood
	wheel.position = Vector3(0.42, 1.08, 0.15)
	wheel.rotation = Vector3(0, 0, PI / 2.0)
	r.add_child(wheel)
	for i in 4:  # rayons et marches
		K.box(r, Vector3(0.05, 1.26, 0.05), wood, Vector3(0.42, 1.08, 0.15), Vector3(i * PI / 4.0, 0, 0))
	K.cyl(r, 0.05, 0.05, 0.5, beam, Vector3(0.25, 1.08, 0.15), Vector3(0, 0, PI / 2.0))  # axe et tambour
	K.cyl(r, 0.1, 0.1, 0.16, K.col(ROPE), Vector3(0.1, 1.08, 0.15), Vector3(0, 0, PI / 2.0), 8)


## Table des cartes : table en chêne à pieds tournés, carte marine déroulée tenue par des poids (mer, côtes,
## route tracée), compas à pointes, longue-vue en laiton, bougeoir, rouleaux de cartes rangés dessous.
static func _chart_table(r: Node3D) -> void:
	var oak := K.tex("plank", "a07850")
	var brass := K.col("c8a040", 0.35, 0.8)
	K.box(r, Vector3(0.92, 0.07, 0.72), oak, Vector3(0, 0.74, 0))
	K.box(r, Vector3(0.84, 0.1, 0.64), K.tex("plank", "8a6440"), Vector3(0, 0.66, 0))  # ceinture
	for sx: float in [-0.38, 0.38]:
		for sz: float in [-0.28, 0.28]:
			K.cyl(r, 0.04, 0.05, 0.62, K.tex("wood_side"), Vector3(sx, 0.31, sz), Vector3.ZERO, 6)
			K.ball(r, 0.055, K.tex("wood_side"), Vector3(sx, 0.4, sz))
	K.box(r, Vector3(0.76, 0.04, 0.56), oak, Vector3(0, 0.16, 0))  # tablette basse
	for i in 4:  # rouleaux de cartes
		K.cyl(r, 0.045, 0.045, 0.5, K.col("e8d8a8"), Vector3(-0.2 + i * 0.13, 0.22, 0), Vector3(PI / 2.0, 0, 0), 6)
	K.box(r, Vector3(0.78, 0.012, 0.56), K.col("e8d8a8", 0.95), Vector3(0, 0.785, 0))  # carte
	K.box(r, Vector3(0.36, 0.014, 0.3), K.col("7aa8c8", 0.9), Vector3(-0.15, 0.79, -0.06))  # mer
	K.box(r, Vector3(0.2, 0.016, 0.16), K.col("8ab070", 0.9), Vector3(0.18, 0.791, 0.1))  # terres
	K.box(r, Vector3(0.12, 0.016, 0.08), K.col("8ab070", 0.9), Vector3(-0.22, 0.791, 0.12))
	K.box(r, Vector3(0.34, 0.018, 0.012), K.col("a03030"), Vector3(0.0, 0.793, -0.02), Vector3(0, 0.5, 0))  # route
	for p: Vector3 in [Vector3(-0.36, 0.8, -0.25), Vector3(0.36, 0.8, -0.25), Vector3(0.36, 0.8, 0.25)]:
		K.cyl(r, 0.035, 0.035, 0.04, K.col(IRON, 0.5, 0.6), p, Vector3.ZERO, 6)  # poids
	for sd: float in [-1.0, 1.0]:  # compas à pointes
		K.box(r, Vector3(0.012, 0.012, 0.16), brass, Vector3(0.1 + sd * 0.025, 0.8, 0.12), Vector3(0, sd * 0.25, 0))
	K.cyl(r, 0.022, 0.03, 0.34, brass, Vector3(-0.28, 0.81, 0.2), Vector3(0, 0.3, PI / 2.0), 8)  # longue-vue
	K.cyl(r, 0.04, 0.05, 0.02, brass, Vector3(0.33, 0.79, -0.05), Vector3.ZERO, 8)  # bougeoir
	K.cyl(r, 0.018, 0.018, 0.1, K.col("f0e8c8"), Vector3(0.33, 0.85, -0.05), Vector3.ZERO, 6)
	K.flame(r, Vector3(0.33, 0.92, -0.05), 0.25)


## Bureau du capitaine : bureau à caissons et tiroirs (poignées en laiton), plateau de cuir, livre de bord
## ouvert, encrier et plume, globe sur pied, sablier, fauteuil derrière.
static func _captain_desk(r: Node3D) -> void:
	var oak := K.tex("plank", "8a5a38")
	var brass := K.col("c8a040", 0.35, 0.8)
	for sx: float in [-0.32, 0.32]:  # deux caissons à tiroirs
		K.box(r, Vector3(0.26, 0.68, 0.5), oak, Vector3(sx, 0.34, -0.15))
		for j in 3:
			K.box(r, Vector3(0.22, 0.17, 0.02), K.tex("plank", "a87048"), Vector3(sx, 0.13 + j * 0.2, -0.41))
			K.ball(r, 0.018, brass, Vector3(sx, 0.13 + j * 0.2, -0.43))
	K.box(r, Vector3(0.94, 0.06, 0.6), oak, Vector3(0, 0.71, -0.15))
	K.box(r, Vector3(0.76, 0.01, 0.42), K.col("3a5a3a", 0.7), Vector3(0, 0.745, -0.15))  # plateau de cuir
	K.box(r, Vector3(0.16, 0.025, 0.22), K.col("f2ead6"), Vector3(-0.08, 0.76, -0.18), Vector3(0, 0, 0.06))  # livre
	K.box(r, Vector3(0.16, 0.025, 0.22), K.col("f2ead6"), Vector3(0.08, 0.76, -0.18), Vector3(0, 0, -0.06))
	K.box(r, Vector3(0.34, 0.015, 0.24), K.col("6a2a20"), Vector3(0, 0.748, -0.18))
	K.cyl(r, 0.03, 0.035, 0.05, K.col("1a1a2a", 0.3), Vector3(0.25, 0.77, -0.3), Vector3.ZERO, 8)  # encrier
	K.box(r, Vector3(0.012, 0.2, 0.03), K.col("f4f0e8"), Vector3(0.27, 0.84, -0.29), Vector3(0.3, 0, -0.3))  # plume
	K.cyl(r, 0.02, 0.05, 0.12, brass, Vector3(-0.32, 0.8, 0.02), Vector3.ZERO, 6)  # globe sur pied
	K.ball(r, 0.11, K.col("4a7ab0", 0.6), Vector3(-0.32, 0.97, 0.02))
	K.ball(r, 0.112, K.col("8ab070", 0.7), Vector3(-0.32, 0.97, 0.02), Vector3(0.6, 0.9, 0.8))
	K.box(r, Vector3(0.012, 0.26, 0.012), brass, Vector3(-0.32, 0.97, 0.02), Vector3(0, 0, 0.4))
	for y: float in [0.765, 0.875]:  # sablier
		K.cyl(r, 0.035, 0.035, 0.012, oak, Vector3(0.3, y, 0), Vector3.ZERO, 6)
	K.cyl(r, 0.005, 0.03, 0.05, K.col("e8e0c0", 0.2), Vector3(0.3, 0.795, 0), Vector3.ZERO, 6)
	K.cyl(r, 0.03, 0.005, 0.05, K.col("e8e0c0", 0.2), Vector3(0.3, 0.845, 0), Vector3.ZERO, 6)
	K.box(r, Vector3(0.44, 0.06, 0.4), K.col("7a2a2a", 0.8), Vector3(0, 0.46, 0.3))  # fauteuil
	K.box(r, Vector3(0.44, 0.5, 0.06), oak, Vector3(0, 0.72, 0.47))
	K.legs(r, 0.42, 0.36, 0.43, oak, Vector3(0, 0, 0.3), 0.05)


## Lanterne à bougie (lumière la nuit).
static func _lantern(r: Node3D, p: Vector3) -> void:
	var iron := K.col("2a2a30", 0.5, 0.6)
	K.box(r, Vector3(0.16, 0.02, 0.16), iron, p + Vector3(0, 0.22, 0))
	K.box(r, Vector3(0.13, 0.18, 0.13), K.col("ffd890", 0.6, 0.0, 3.0), p + Vector3(0, 0.12, 0))
	K.box(r, Vector3(0.16, 0.02, 0.16), iron, p)
	K.light(r, p + Vector3(0, 0.12, -0.1), 0.6, 4.0)


## Ancre de l'enseigne (verge, jas, bras et pattes) dans le plan XY.
static func _anchor(r: Node3D, p: Vector3, s: float) -> void:
	var iron := K.col("2a2a30", 0.5, 0.6)
	K.box(r, Vector3(0.05, 0.9, 0.03) * s, iron, p)
	K.box(r, Vector3(0.5, 0.05, 0.03) * s, iron, p + Vector3(0, 0.33, -0.005) * s)
	for sd: float in [-1.0, 1.0]:
		K.box(r, Vector3(0.45, 0.06, 0.03) * s, iron, p + Vector3(sd * 0.17, -0.36, 0) * s, Vector3(0, 0, sd * 0.6))
	K.box(r, Vector3(0.12, 0.12, 0.03) * s, iron, p + Vector3(0, 0.5, 0) * s, Vector3(0, 0, PI / 4.0))


## Rouleau de corde posé à plat.
static func _coil(r: Node3D, p: Vector3, rad: float) -> void:
	var t := TorusMesh.new()
	t.inner_radius = rad * 0.45
	t.outer_radius = rad
	t.rings = 10
	t.ring_segments = 5
	var mi := MeshInstance3D.new()
	mi.mesh = t
	mi.material_override = K.col(ROPE)
	mi.position = p + Vector3(0, rad * 0.3, 0)
	mi.scale = Vector3(1, 0.7, 1)
	r.add_child(mi)
