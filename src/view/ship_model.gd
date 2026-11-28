class_name ShipModel
extends RefCounted
## Modèle 3D d'un navire (1.5), construit à partir de son plan : coque arrondie (proue effilée, poupe large),
## armature de poutres fines et courbées, ponts en planches, cabine du capitaine (lit, table des cartes), pièces
## de la cale (murs fins), hamacs, coffres, trappes en grille de fer, canons et sabords, mâts, vergues, voiles
## carrées ou triangulaires, beaupré, filets (haubans), nid-de-pie, gouvernail et barre.
## Trois maillages seulement (coque, détails, voiles), couleurs de sommets.
## opts : "mode" = "full" (entier), "cut" (coupe de côté : la moitié tribord est retirée), "layer" (jusqu'au
## niveau "layer", 1 = fond de cale) ; "progress" (0..1) = avancement du chantier (armature, coque, pont, gréement).

const WOOD := "7a5634"
const WOOD2 := "6e4c2e"
const DARK := "3a2a1e"
const BOTTOM := "4a3a2c"
const DECK := "a07a4c"
const DECK2 := "94704a"
const IRON := "2e2e32"
const CLOTH := "efe6d0"
const GOLD := "c49e54"


static func build(d: Dictionary, opts: Dictionary = {}) -> Node3D:
	var root := Node3D.new()
	var mode := str(opts.get("mode", "full"))
	var layer := int(opts.get("layer", 99))
	var prog := float(opts.get("progress", 1.0))
	var h := int(d["height"])
	var top_cut := 99.0 if mode != "layer" else level_y(d, layer) + 0.05
	var hull := SurfaceTool.new()
	hull.begin(Mesh.PRIMITIVE_TRIANGLES)
	var det := SurfaceTool.new()
	det.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sails := SurfaceTool.new()
	sails.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := mode == "cut"
	_ribs(det, d, half, top_cut, 1.0 if prog < 0.3 else 1.0, prog)
	if prog >= 0.3:
		_hull(hull, d, half, top_cut, clampf((prog - 0.3) / 0.3, 0.0, 1.0))
	if prog >= 0.6:
		for k in range(1, h + 1):
			if level_y(d, k) <= top_cut:
				_deck(det, d, level_y(d, k), half, k == h)
		_interior(det, d, top_cut, mode)
		_cannons(det, d, top_cut, half)
	if prog >= 0.8:
		_fittings(det, d, top_cut, half, mode)
		if mode == "full" and prog >= 0.9:
			_rigging(det, sails, d)
	root.add_child(_mesh(hull, true))
	root.add_child(_mesh(det, true))
	if mode == "full" and prog >= 0.9:
		var sm := _mesh(sails, true)
		var mat: StandardMaterial3D = sm.mesh.surface_get_material(0) if sm.mesh.get_surface_count() > 0 else null
		if mat != null:  # toile éclairée par transparence, comme une vraie voile
			mat.backlight_enabled = true
			mat.backlight = Color(0.55, 0.52, 0.45)
		root.add_child(sm)
	return root


## Hauteur (repère du navire) du plancher du niveau k (1 = fond de cale, h = pont principal).
static func level_y(d: Dictionary, k: int) -> float:
	var h := int(d["height"])
	return ShipDesign.deck_y(d) - float(h - clampi(k, 1, h)) * 1.0


static func _mesh(st: SurfaceTool, double_sided: bool) -> MeshInstance3D:
	st.index()
	var mi := MeshInstance3D.new()
	var m := st.commit()
	if m != null and m.get_surface_count() > 0:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = 0.85
		if double_sided:
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.surface_set_material(0, mat)
	mi.mesh = m
	return mi


# --- Coque ---


## Section de la coque à la position z : points du plat-bord (u = 0) à la quille (u = 1), côté bâbord (x > 0).
static func _section(d: Dictionary, z: float, n: int) -> Array[Vector3]:
	var length := float(d["length"])
	var t := clampf(z / (length * 0.5), -1.0, 1.0)
	var hw := ShipDesign.half_width_at(d, z)
	var top := ShipDesign.deck_y(d) + 0.45 + 0.35 * t * t  # tonture : l'avant et l'arrière remontent
	var bottom := -ShipDesign.draft(d) * (1.0 - 0.55 * pow(absf(t), 4.0))
	var out: Array[Vector3] = []
	for i in n + 1:
		var u := float(i) / n
		out.append(Vector3(hw * sqrt(maxf(0.0, 1.0 - pow(u, 3.0))), lerpf(top, bottom, u), z))
	return out


static func _hull_color(p: Vector3, i: int, d: Dictionary) -> Color:
	if i == 0:
		return Color(DARK)
	if p.y < -0.05:
		return Color(BOTTOM)
	if d.get("role", "war") == "war" and absf(p.y - (ShipDesign.deck_y(d) - 0.45)) < 0.12:
		return Color(GOLD).darkened(0.15)  # bande peinte des sabords
	return Color(WOOD if i % 2 == 0 else WOOD2)


static func _hull(st: SurfaceTool, d: Dictionary, half: bool, top_cut: float, strakes: float) -> void:
	var length := float(d["length"])
	var ns := int(length * 2.0)
	var nu := 8
	var max_i := ceili(strakes * nu)  # en chantier : bordages posés de la quille vers le haut
	for side: float in [1.0] if half else [1.0, -1.0]:
		for s in ns:
			var z0 := -length * 0.5 + length * float(s) / ns
			var z1 := -length * 0.5 + length * float(s + 1) / ns
			var a := _section(d, z0, nu)
			var b := _section(d, z1, nu)
			for i in nu:
				if nu - 1 - i >= max_i:
					continue
				var p00 := Vector3(a[i].x * side, a[i].y, a[i].z)
				var p01 := Vector3(a[i + 1].x * side, a[i + 1].y, a[i + 1].z)
				var p10 := Vector3(b[i].x * side, b[i].y, b[i].z)
				var p11 := Vector3(b[i + 1].x * side, b[i + 1].y, b[i + 1].z)
				if p00.y > top_cut and p01.y > top_cut:
					continue
				_quad(st, p00, p10, p11, p01, _hull_color(a[i], i, d), side > 0.0)
	# tableau arrière (poupe)
	if strakes >= 1.0:
		var sec := _section(d, length * 0.5, nu)
		for i in nu:
			var c := Color(WOOD2)
			var p0 := sec[i]
			var p1 := sec[i + 1]
			if p0.y > top_cut:
				continue
			_quad(
				st,
				Vector3(-p0.x, p0.y, p0.z),
				Vector3(p0.x, p0.y, p0.z),
				Vector3(p1.x, p1.y, p1.z),
				Vector3(-p1.x, p1.y, p1.z),
				c,
				true
			)


## Armature : poutres fines et courbées (une par bloc et par niveau), quille et étrave.
static func _ribs(st: SurfaceTool, d: Dictionary, half: bool, top_cut: float, _a: float, prog: float) -> void:
	var length := float(d["length"])
	var n := int(d["length"])
	var shown := n if prog >= 0.3 else maxi(1, ceili(n * prog / 0.3))
	for s in shown:
		var z := -length * 0.5 + 0.5 + float(s) * (length - 1.0) / maxf(1.0, n - 1)
		var sec := _section(d, z, 6)
		for side: float in [1.0] if half else [1.0, -1.0]:
			for i in 6:
				var p0 := Vector3(sec[i].x * side * 0.97, minf(sec[i].y, top_cut), z)
				var p1 := Vector3(sec[i + 1].x * side * 0.97, minf(sec[i + 1].y, top_cut), z)
				_beam(st, p0, p1, 0.07, Color("8a6440"))
	var keel_y := -ShipDesign.draft(d) + 0.05
	_beam(st, Vector3(0, keel_y, -length * 0.5 + 0.3), Vector3(0, keel_y, length * 0.5), 0.16, Color(DARK))
	var bow := _section(d, -length * 0.5, 4)
	_beam(st, Vector3(0, bow[4].y, bow[4].z), Vector3(0, minf(bow[0].y, top_cut), bow[0].z - 0.2), 0.14, Color(DARK))


## Pont (planches dans la longueur, une latte sur deux un peu plus sombre).
static func _deck(st: SurfaceTool, d: Dictionary, y: float, half: bool, main: bool) -> void:
	var length := float(d["length"])
	var ns := int(length * 2.0)
	var strip := 0.3
	for s in ns:
		var z0 := -length * 0.5 + length * float(s) / ns
		var z1 := -length * 0.5 + length * float(s + 1) / ns
		var w0 := _width_at_y(d, z0, y) * 0.98
		var w1 := _width_at_y(d, z1, y) * 0.98
		var nstrip := maxi(1, ceili(maxf(w0, w1) / strip))
		for k in nstrip:
			var f0 := float(k) / nstrip
			var f1 := float(k + 1) / nstrip
			var c := Color(DECK if k % 2 == 0 else DECK2)
			if not main:
				c = c.darkened(0.15)
			for side: float in [1.0] if half else [1.0, -1.0]:
				_quad(
					st,
					Vector3(w0 * f0 * side, y, z0),
					Vector3(w1 * f0 * side, y, z1),
					Vector3(w1 * f1 * side, y, z1),
					Vector3(w0 * f1 * side, y, z0),
					c,
					side < 0.0
				)


## Demi-largeur intérieure de la coque à la hauteur y.
static func _width_at_y(d: Dictionary, z: float, y: float) -> float:
	var sec := _section(d, z, 12)
	for i in 12:
		if sec[i + 1].y <= y:
			var f := (y - sec[i + 1].y) / maxf(0.001, sec[i].y - sec[i + 1].y)
			return lerpf(sec[i + 1].x, sec[i].x, f)
	return sec[0].x


# --- Intérieur : cabine, pièces de la cale, hamacs, coffres, trappes ---


static func _interior(st: SurfaceTool, d: Dictionary, top_cut: float, mode: String) -> void:
	var length := float(d["length"])
	var h := int(d["height"])
	var dy := ShipDesign.deck_y(d)
	var hold := level_y(d, 1)
	var plank := Color("8a6440")
	# cabine du capitaine à la poupe (murs fins, toit sauf en coupe / par couche)
	var cz0 := 0.28 * length
	var cz1 := 0.46 * length - 0.2
	var cw := _width_at_y(d, cz0, dy) * 0.8
	if dy <= top_cut:
		for side: float in [1.0, -1.0]:
			if mode == "cut" and side < 0.0:
				continue
			_box(st, Vector3(cw * side, dy + 0.8, (cz0 + cz1) * 0.5), Vector3(0.08, 1.6, cz1 - cz0), plank)
		_box(st, Vector3(0, dy + 0.8, cz1), Vector3(cw * 2.0, 1.6, 0.08), plank)
		for wx: float in [-0.5, 0.5]:
			_box(st, Vector3(wx * cw, dy + 1.0, cz1 + 0.05), Vector3(0.35, 0.35, 0.04), Color("bcd8ec"))
		_box(st, Vector3(cw * 0.55, dy + 0.8, cz0), Vector3(cw * 0.9, 1.6, 0.08), plank)
		_box(st, Vector3(-cw * 0.65, dy + 0.8, cz0), Vector3(cw * 0.7, 1.6, 0.08), plank)
		if mode == "full":
			_box(st, Vector3(0, dy + 1.64, (cz0 + cz1) * 0.5), Vector3(cw * 2.1, 0.1, cz1 - cz0 + 0.2), Color(DECK2))
		# lit du capitaine et table des cartes
		_box(st, Vector3(-cw * 0.55, dy + 0.22, cz1 - 0.6), Vector3(0.8, 0.3, 1.1), Color("6e4e30"))
		_box(st, Vector3(-cw * 0.55, dy + 0.4, cz1 - 0.6), Vector3(0.72, 0.08, 1.0), Color("8c2420"))
		_box(st, Vector3(cw * 0.35, dy + 0.55, (cz0 + cz1) * 0.5), Vector3(0.9, 0.06, 0.7), Color("7a5836"))
		_box(st, Vector3(cw * 0.35, dy + 0.27, (cz0 + cz1) * 0.5), Vector3(0.12, 0.5, 0.12), Color(DARK))
		_box(st, Vector3(cw * 0.35, dy + 0.59, (cz0 + cz1) * 0.5), Vector3(0.6, 0.01, 0.45), Color("e8dcc0"))
	if h < 2 and mode == "full":
		return
	# pièces de la cale : cloisons fines
	var rooms := int(d["rooms"])
	for r in rooms:
		var z := lerpf(-0.3, 0.2, float(r + 1) / (rooms + 1)) * length
		var lv := 1 + r % maxi(1, h - 1)
		var y := level_y(d, lv)
		if y + 0.9 > top_cut:
			continue
		var wy := _width_at_y(d, z, y + 0.5) * 0.95
		_box(st, Vector3(0, y + 0.45, z), Vector3(wy * 2.0, 0.9, 0.06), plank)
	# hamacs en rangées dans la cale (ou sous le pont s'il n'y a qu'un niveau)
	var ny := hold if h >= 2 else dy - 0.6
	var n := int(d["hammocks"])
	for i in n:
		var row := i % 2
		var z := lerpf(-0.25, 0.15, float(i / 2) / maxf(1.0, ceilf(n / 2.0) - 1.0)) * length
		var x := (0.45 if row == 0 else -0.45) * _width_at_y(d, z, ny + 0.6)
		if ny + 0.6 <= top_cut:
			_box(st, Vector3(x, ny + 0.55, z), Vector3(0.45, 0.06, 0.95), Color("d8ccb0"))
			_beam(st, Vector3(x, ny + 0.58, z - 0.5), Vector3(x, ny + 0.95, z - 0.55), 0.02, Color(DARK))
			_beam(st, Vector3(x, ny + 0.58, z + 0.5), Vector3(x, ny + 0.95, z + 0.55), 0.02, Color(DARK))
	# coffres de cale
	for i in int(d["chests"]):
		var z := lerpf(-0.35, 0.25, fmod(i * 0.381, 1.0)) * length
		var x := lerpf(-0.4, 0.4, fmod(i * 0.618, 1.0)) * _width_at_y(d, z, hold + 0.3)
		if hold + 0.4 <= top_cut:
			_box(st, Vector3(x, hold + 0.2, z), Vector3(0.6, 0.4, 0.4), Color("6e4e30"))
			_box(st, Vector3(x, hold + 0.36, z), Vector3(0.62, 0.05, 0.42), Color("4a4a50"))


static func _cannons(st: SurfaceTool, d: Dictionary, top_cut: float, half: bool) -> void:
	var length := float(d["length"])
	var n := int(d["cannons"])
	if n <= 0:
		return
	var decks := ShipDesign.gun_decks(d)
	var per_side := ceili(n / 2.0 / decks)
	var placed := 0
	for gd in decks:
		var lv := int(d["height"]) - gd
		var y := level_y(d, lv) + 0.45
		if y > top_cut:
			continue
		for i in per_side:
			if placed >= n:
				return
			var z := lerpf(-0.3, 0.22, (i + 0.5) / per_side) * length
			for side: float in [1.0, -1.0]:
				if half and side < 0.0:
					placed += 1
					continue
				var hw := _width_at_y(d, z, y)
				_box(st, Vector3((hw + 0.02) * side, y, z), Vector3(0.06, 0.34, 0.34), Color("1a1410"))  # sabord
				_beam(st, Vector3((hw - 0.7) * side, y, z), Vector3((hw + 0.25) * side, y, z), 0.13, Color(IRON))
				_box(st, Vector3((hw - 0.75) * side, y - 0.2, z), Vector3(0.45, 0.16, 0.36), Color("5a3e28"))
				placed += 1


# --- Accastillage : gouvernail, barre, trappes, rambarde, beaupré, lanterne ---


static func _fittings(st: SurfaceTool, d: Dictionary, top_cut: float, half: bool, mode: String) -> void:
	var length := float(d["length"])
	var dy := ShipDesign.deck_y(d)
	var keel := -ShipDesign.draft(d)
	var stern := length * 0.5
	_box(st, Vector3(0, (keel + dy) * 0.5, stern + 0.12), Vector3(0.1, dy - keel, 0.5), Color(DARK))  # gouvernail
	if dy <= top_cut:
		var wz := 0.42 * length - 0.9
		_beam(st, Vector3(0, dy, wz), Vector3(0, dy + 0.9, wz), 0.08, Color(DARK))
		for i in 8:  # barre à roue
			var a := TAU * i / 8.0
			_beam(
				st,
				Vector3(0, dy + 0.9, wz),
				Vector3(0, dy + 0.9 + cos(a) * 0.4, wz + sin(a) * 0.4),
				0.04,
				Color("8a6440")
			)
		for i in int(d["hatches"]):  # trappes en grille de fer
			var z := lerpf(-0.25, 0.15, (i + 0.5) / float(int(d["hatches"]))) * length
			_box(st, Vector3(0, dy + 0.04, z), Vector3(0.95, 0.06, 0.95), Color(IRON))
			for k in 4:
				_box(st, Vector3(-0.36 + k * 0.24, dy + 0.08, z), Vector3(0.05, 0.04, 0.95), Color("4a4a52"))
				_box(st, Vector3(0, dy + 0.08, z - 0.36 + k * 0.24), Vector3(0.95, 0.04, 0.05), Color("4a4a52"))
		var ns := int(length)
		for s in ns:  # rambarde
			var z := -length * 0.5 + 1.0 + float(s) * (length - 1.5) / maxf(1.0, ns - 1)
			var hw := _width_at_y(d, z, dy) * 0.96
			for side: float in [1.0] if half else [1.0, -1.0]:
				_beam(st, Vector3(hw * side, dy, z), Vector3(hw * side, dy + 0.5, z), 0.05, Color(DARK))
	if d.get("bowsprit", false) and mode != "layer":  # proue et beaupré
		var bow := Vector3(0, dy + 0.6, -length * 0.5)
		_beam(st, bow, bow + Vector3(0, 0.15 * length, -0.3 * length).normalized() * 0.3 * length, 0.12, Color(DARK))
		_box(st, Vector3(0, dy + 0.2, -length * 0.5 + 0.2), Vector3(0.2, 0.3, 0.3), Color(GOLD))
	if mode == "full":
		_box(st, Vector3(0, dy + 2.2, stern - 0.1), Vector3(0.22, 0.32, 0.22), Color("ffcc66"))  # lanterne de poupe


# --- Gréement : mâts, vergues, voiles, filets, nid-de-pie ---


static func _rigging(st: SurfaceTool, sails: SurfaceTool, d: Dictionary) -> void:
	var length := float(d["length"])
	var dy := ShipDesign.deck_y(d)
	var mh := ShipDesign.mast_height(d)
	var n := int(d["masts"])
	var square: bool = d["sails"] == "square"
	var main := n / 2
	for i in n:
		var z := ShipDesign.mast_z(d, i)
		var hh := mh * (1.0 if i == main else 0.85)
		_beam(st, Vector3(0, -ShipDesign.draft(d) + 0.2, z), Vector3(0, dy + hh, z), 0.2, Color("6a4428"))
		var hw := _width_at_y(d, z, dy) * 0.96
		if d.get("nets", false):  # haubans et enfléchures
			for side: float in [1.0, -1.0]:
				for k in 3:
					var foot := Vector3(hw * side, dy + 0.4, z - 0.5 + k * 0.5)
					_beam(st, foot, Vector3(0.1 * side, dy + hh * 0.78, z), 0.03, Color(DARK))
				for r in 5:
					var f := (r + 1) / 6.0
					var a := Vector3(hw * side, dy + 0.4, z - 0.5).lerp(Vector3(0.1 * side, dy + hh * 0.78, z), f)
					var b := Vector3(hw * side, dy + 0.4, z + 0.5).lerp(Vector3(0.1 * side, dy + hh * 0.78, z), f)
					_beam(st, a, b, 0.02, Color(DARK))
		if d.get("crows_nest", false) and i == main:
			_box(st, Vector3(0, dy + hh * 0.78, z), Vector3(1.0, 0.12, 1.0), Color("6e4e30"))
			for side: float in [-0.5, 0.5]:
				_box(st, Vector3(side, dy + hh * 0.78 + 0.25, z), Vector3(0.05, 0.4, 1.0), Color("6e4e30"))
				_box(st, Vector3(0, dy + hh * 0.78 + 0.25, z + side), Vector3(1.0, 0.4, 0.05), Color("6e4e30"))
		if square:
			var yards := [0.38, 0.62, 0.86]
			for k in 2:
				var y0 := dy + hh * float(yards[k])
				var y1 := dy + hh * float(yards[k + 1]) - 0.15
				var w0 := hw * (1.5 - k * 0.35)
				var w1 := hw * (1.2 - k * 0.3)
				_beam(st, Vector3(-w0, y0, z - 0.1), Vector3(w0, y0, z - 0.1), 0.09, Color("6a4428"))
				_beam(st, Vector3(-w1, y1 + 0.15, z - 0.1), Vector3(w1, y1 + 0.15, z - 0.1), 0.08, Color("6a4428"))
				_sail_quad(
					sails,
					Vector3(-w1, y1, z - 0.15),
					Vector3(w1, y1, z - 0.15),
					Vector3(w0, y0, z - 0.15),
					Vector3(-w0, y0, z - 0.15),
					0.35
				)
		else:
			var boom := Vector3(0, dy + 0.9, z + 0.32 * length / maxf(1.0, n))
			_beam(st, Vector3(0, dy + 0.9, z), boom, 0.08, Color("6a4428"))
			_sail_tri(
				sails, Vector3(0, dy + hh * 0.92, z + 0.05), Vector3(0, dy + 1.0, z + 0.05), boom + Vector3(0, 0.1, 0)
			)
	if d.get("bowsprit", false):  # foc entre le beaupré et le mât de misaine
		var tip := (
			Vector3(0, dy + 0.6, -length * 0.5) + Vector3(0, 0.15 * length, -0.3 * length).normalized() * 0.3 * length
		)
		var fz := ShipDesign.mast_z(d, 0)
		_sail_tri(sails, Vector3(0, dy + mh * 0.75, fz - 0.1), tip, Vector3(0, dy + 1.2, fz - 1.0))


static func _sail_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, dd: Vector3, bulge: float) -> void:
	var n := 4
	for i in n:
		for j in n:
			var p := func(u: float, v: float) -> Vector3:
				var top := a.lerp(b, u)
				var bot := dd.lerp(c, u)
				var q := top.lerp(bot, v)
				q.z -= bulge * sin(PI * u) * sin(PI * clampf(v * 0.9 + 0.1, 0.0, 1.0))
				return q
			var col := Color(CLOTH) if (i + j) % 2 == 0 else Color(CLOTH).darkened(0.04)
			_quad(
				st,
				p.call(i / 4.0, j / 4.0),
				p.call((i + 1) / 4.0, j / 4.0),
				p.call((i + 1) / 4.0, (j + 1) / 4.0),
				p.call(i / 4.0, (j + 1) / 4.0),
				col,
				true
			)


static func _sail_tri(st: SurfaceTool, top: Vector3, a: Vector3, b: Vector3) -> void:
	var n := (b - a).cross(top - a).normalized()
	st.set_color(Color(CLOTH))
	for p: Vector3 in [top, a, b]:
		st.set_normal(n)
		st.add_vertex(p)


# --- Primitives ---


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, dd: Vector3, col: Color, flip: bool) -> void:
	var n := (b - a).cross(dd - a).normalized()
	if flip:
		n = -n
	st.set_color(col)
	var tris := [a, b, c, a, c, dd] if not flip else [a, c, b, a, dd, c]
	for p: Vector3 in tris:
		st.set_normal(n)
		st.add_vertex(p)


static func _box(st: SurfaceTool, c: Vector3, s: Vector3, col: Color) -> void:
	var h := s * 0.5
	var faces := [
		[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)],
		[Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
		[Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)],
		[Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
		[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)],
		[Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)]
	]
	st.set_color(col)
	for f: Array in faces:
		var nrm: Vector3 = f[0]
		var u: Vector3 = f[1] * h
		var v: Vector3 = f[2] * h
		var o: Vector3 = c + nrm * h
		var pts := [o - u - v, o + u - v, o + u + v, o - u + v]
		for idx: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(nrm)
			st.add_vertex(pts[idx])


## Poutre de section carrée entre deux points.
static func _beam(st: SurfaceTool, a: Vector3, b: Vector3, t: float, col: Color) -> void:
	var dir := b - a
	if dir.length() < 0.001:
		return
	var f := dir.normalized()
	var up := Vector3.UP if absf(f.y) < 0.9 else Vector3.RIGHT
	var r := f.cross(up).normalized() * t * 0.5
	var u := r.cross(f).normalized() * t * 0.5
	var corners := [r + u, -r + u, -r - u, r - u]
	st.set_color(col)
	for i in 4:
		var c0: Vector3 = corners[i]
		var c1: Vector3 = corners[(i + 1) % 4]
		var n := (c0 + c1).normalized()
		for p: Vector3 in [a + c0, b + c0, b + c1, a + c0, b + c1, a + c1]:
			st.set_normal(n)
			st.add_vertex(p)
