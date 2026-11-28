class_name ShipModelParts
extends RefCounted
## Pièces du modèle de navire (1.5) : intérieur (cabine, cale, hamacs, coffres), canons, accastillage (gouvernail,
## barre, trappes, rambarde, beaupré) et gréement (mâts, vergues, voiles, filets, nid-de-pie). Voir ShipModel.

# --- Intérieur : cabine, pièces de la cale, hamacs, coffres, trappes ---


static func interior(st: SurfaceTool, d: Dictionary, top_cut: float, mode: String) -> void:
	var length := float(d["length"])
	var h := int(d["height"])
	var dy := ShipDesign.deck_y(d)
	var hold := ShipModel.level_y(d, 1)
	var plank := Color("8a6440")
	# cabine du capitaine à la poupe (murs fins, toit sauf en coupe / par couche)
	var cz0 := 0.28 * length
	var cz1 := 0.46 * length - 0.2
	var cw := ShipModel._width_at_y(d, cz0, dy) * 0.8
	if dy <= top_cut:
		for side: float in [1.0, -1.0]:
			if mode == "cut" and side < 0.0:
				continue
			ShipModel._box(st, Vector3(cw * side, dy + 0.8, (cz0 + cz1) * 0.5), Vector3(0.08, 1.6, cz1 - cz0), plank)
		ShipModel._box(st, Vector3(0, dy + 0.8, cz1), Vector3(cw * 2.0, 1.6, 0.08), plank)
		for wx: float in [-0.5, 0.5]:
			ShipModel._box(st, Vector3(wx * cw, dy + 1.0, cz1 + 0.05), Vector3(0.35, 0.35, 0.04), Color("bcd8ec"))
		ShipModel._box(st, Vector3(cw * 0.55, dy + 0.8, cz0), Vector3(cw * 0.9, 1.6, 0.08), plank)
		ShipModel._box(st, Vector3(-cw * 0.65, dy + 0.8, cz0), Vector3(cw * 0.7, 1.6, 0.08), plank)
		if mode == "full":
			ShipModel._box(
				st,
				Vector3(0, dy + 1.64, (cz0 + cz1) * 0.5),
				Vector3(cw * 2.1, 0.1, cz1 - cz0 + 0.2),
				Color(ShipModel.DECK2)
			)
		# lit du capitaine et table des cartes
		ShipModel._box(st, Vector3(-cw * 0.55, dy + 0.22, cz1 - 0.6), Vector3(0.8, 0.3, 1.1), Color("6e4e30"))
		ShipModel._box(st, Vector3(-cw * 0.55, dy + 0.4, cz1 - 0.6), Vector3(0.72, 0.08, 1.0), Color("8c2420"))
		ShipModel._box(st, Vector3(cw * 0.35, dy + 0.55, (cz0 + cz1) * 0.5), Vector3(0.9, 0.06, 0.7), Color("7a5836"))
		ShipModel._box(
			st, Vector3(cw * 0.35, dy + 0.27, (cz0 + cz1) * 0.5), Vector3(0.12, 0.5, 0.12), Color(ShipModel.DARK)
		)
		ShipModel._box(st, Vector3(cw * 0.35, dy + 0.59, (cz0 + cz1) * 0.5), Vector3(0.6, 0.01, 0.45), Color("e8dcc0"))
	if h < 2 and mode == "full":
		return
	# pièces de la cale : cloisons fines
	var rooms := int(d["rooms"])
	for r in rooms:
		var z := lerpf(-0.3, 0.2, float(r + 1) / (rooms + 1)) * length
		var lv := 1 + r % maxi(1, h - 1)
		var y := ShipModel.level_y(d, lv)
		if y + 0.9 > top_cut:
			continue
		var wy := ShipModel._width_at_y(d, z, y + 0.5) * 0.95
		ShipModel._box(st, Vector3(0, y + 0.45, z), Vector3(wy * 2.0, 0.9, 0.06), plank)
	# hamacs en rangées dans la cale (ou sous le pont s'il n'y a qu'un niveau)
	var ny := hold if h >= 2 else dy - 0.6
	var n := int(d["hammocks"])
	for i in n:
		var row := i % 2
		var z := lerpf(-0.25, 0.15, float(i / 2) / maxf(1.0, ceilf(n / 2.0) - 1.0)) * length
		var x := (0.45 if row == 0 else -0.45) * ShipModel._width_at_y(d, z, ny + 0.6)
		if ny + 0.6 <= top_cut:
			ShipModel._box(st, Vector3(x, ny + 0.55, z), Vector3(0.45, 0.06, 0.95), Color("d8ccb0"))
			ShipModel._beam(
				st, Vector3(x, ny + 0.58, z - 0.5), Vector3(x, ny + 0.95, z - 0.55), 0.02, Color(ShipModel.DARK)
			)
			ShipModel._beam(
				st, Vector3(x, ny + 0.58, z + 0.5), Vector3(x, ny + 0.95, z + 0.55), 0.02, Color(ShipModel.DARK)
			)
	# coffres de cale
	for i in int(d["chests"]):
		var z := lerpf(-0.35, 0.25, fmod(i * 0.381, 1.0)) * length
		var x := lerpf(-0.4, 0.4, fmod(i * 0.618, 1.0)) * ShipModel._width_at_y(d, z, hold + 0.3)
		if hold + 0.4 <= top_cut:
			ShipModel._box(st, Vector3(x, hold + 0.2, z), Vector3(0.6, 0.4, 0.4), Color("6e4e30"))
			ShipModel._box(st, Vector3(x, hold + 0.36, z), Vector3(0.62, 0.05, 0.42), Color("4a4a50"))


static func cannons(st: SurfaceTool, d: Dictionary, top_cut: float, half: bool) -> void:
	var length := float(d["length"])
	var n := int(d["cannons"])
	if n <= 0:
		return
	var decks := ShipDesign.gun_decks(d)
	var per_side := ceili(n / 2.0 / decks)
	var placed := 0
	for gd in decks:
		var lv := int(d["height"]) - gd
		var y := ShipModel.level_y(d, lv) + 0.45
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
				var hw := ShipModel._width_at_y(d, z, y)
				ShipModel._box(st, Vector3((hw + 0.02) * side, y, z), Vector3(0.06, 0.34, 0.34), Color("1a1410"))  # sabord
				ShipModel._beam(
					st, Vector3((hw - 0.7) * side, y, z), Vector3((hw + 0.25) * side, y, z), 0.13, Color(ShipModel.IRON)
				)
				ShipModel._box(st, Vector3((hw - 0.75) * side, y - 0.2, z), Vector3(0.45, 0.16, 0.36), Color("5a3e28"))
				placed += 1


# --- Accastillage : gouvernail, barre, trappes, rambarde, beaupré, lanterne ---


static func fittings(st: SurfaceTool, d: Dictionary, top_cut: float, half: bool, mode: String) -> void:
	var length := float(d["length"])
	var dy := ShipDesign.deck_y(d)
	var keel := -ShipDesign.draft(d)
	var stern := length * 0.5
	var rudder := Vector3(0, (keel + dy) * 0.5, stern + 0.12)  # gouvernail
	ShipModel._box(st, rudder, Vector3(0.1, dy - keel, 0.5), Color(ShipModel.DARK))
	if dy <= top_cut:
		var wz := 0.42 * length - 0.9
		ShipModel._beam(st, Vector3(0, dy, wz), Vector3(0, dy + 0.9, wz), 0.08, Color(ShipModel.DARK))
		for i in 8:  # barre à roue
			var a := TAU * i / 8.0
			ShipModel._beam(
				st,
				Vector3(0, dy + 0.9, wz),
				Vector3(0, dy + 0.9 + cos(a) * 0.4, wz + sin(a) * 0.4),
				0.04,
				Color("8a6440")
			)
		for i in int(d["hatches"]):  # trappes en grille de fer
			var z := lerpf(-0.25, 0.15, (i + 0.5) / float(int(d["hatches"]))) * length
			ShipModel._box(st, Vector3(0, dy + 0.04, z), Vector3(0.95, 0.06, 0.95), Color(ShipModel.IRON))
			for k in 4:
				ShipModel._box(st, Vector3(-0.36 + k * 0.24, dy + 0.08, z), Vector3(0.05, 0.04, 0.95), Color("4a4a52"))
				ShipModel._box(
					st, Vector3(0, dy + 0.08, z - 0.36 + k * 0.24), Vector3(0.95, 0.04, 0.05), Color("4a4a52")
				)
		var ns := int(length)
		for s in ns:  # rambarde
			var z := -length * 0.5 + 1.0 + float(s) * (length - 1.5) / maxf(1.0, ns - 1)
			var hw := ShipModel._width_at_y(d, z, dy) * 0.96
			for side: float in [1.0] if half else [1.0, -1.0]:
				ShipModel._beam(
					st, Vector3(hw * side, dy, z), Vector3(hw * side, dy + 0.5, z), 0.05, Color(ShipModel.DARK)
				)
	if d.get("bowsprit", false) and mode != "layer":  # proue et beaupré
		var bow := Vector3(0, dy + 0.6, -length * 0.5)
		ShipModel._beam(
			st,
			bow,
			bow + Vector3(0, 0.15 * length, -0.3 * length).normalized() * 0.3 * length,
			0.12,
			Color(ShipModel.DARK)
		)
		ShipModel._box(st, Vector3(0, dy + 0.2, -length * 0.5 + 0.2), Vector3(0.2, 0.3, 0.3), Color(ShipModel.GOLD))
	if mode == "full":
		ShipModel._box(st, Vector3(0, dy + 2.2, stern - 0.1), Vector3(0.22, 0.32, 0.22), Color("ffcc66"))  # lanterne de poupe


# --- Gréement : mâts, vergues, voiles, filets, nid-de-pie ---


static func rigging(st: SurfaceTool, sails: SurfaceTool, d: Dictionary) -> void:
	var length := float(d["length"])
	var dy := ShipDesign.deck_y(d)
	var mh := ShipDesign.mast_height(d)
	var n := int(d["masts"])
	var square: bool = d["sails"] == "square"
	var main := n / 2
	for i in n:
		var z := ShipDesign.mast_z(d, i)
		var hh := mh * (1.0 if i == main else 0.85)
		ShipModel._beam(st, Vector3(0, -ShipDesign.draft(d) + 0.2, z), Vector3(0, dy + hh, z), 0.2, Color("6a4428"))
		var hw := ShipModel._width_at_y(d, z, dy) * 0.96
		if d.get("nets", false):  # haubans et enfléchures
			for side: float in [1.0, -1.0]:
				for k in 3:
					var foot := Vector3(hw * side, dy + 0.4, z - 0.5 + k * 0.5)
					ShipModel._beam(st, foot, Vector3(0.1 * side, dy + hh * 0.78, z), 0.03, Color(ShipModel.DARK))
				for r in 5:
					var f := (r + 1) / 6.0
					var a := Vector3(hw * side, dy + 0.4, z - 0.5).lerp(Vector3(0.1 * side, dy + hh * 0.78, z), f)
					var b := Vector3(hw * side, dy + 0.4, z + 0.5).lerp(Vector3(0.1 * side, dy + hh * 0.78, z), f)
					ShipModel._beam(st, a, b, 0.02, Color(ShipModel.DARK))
		if d.get("crows_nest", false) and i == main:
			ShipModel._box(st, Vector3(0, dy + hh * 0.78, z), Vector3(1.0, 0.12, 1.0), Color("6e4e30"))
			for side: float in [-0.5, 0.5]:
				ShipModel._box(st, Vector3(side, dy + hh * 0.78 + 0.25, z), Vector3(0.05, 0.4, 1.0), Color("6e4e30"))
				ShipModel._box(
					st, Vector3(0, dy + hh * 0.78 + 0.25, z + side), Vector3(1.0, 0.4, 0.05), Color("6e4e30")
				)
		if square:
			var yards := [0.38, 0.62, 0.86]
			for k in 2:
				var y0 := dy + hh * float(yards[k])
				var y1 := dy + hh * float(yards[k + 1]) - 0.15
				var w0 := hw * (1.5 - k * 0.35)
				var w1 := hw * (1.2 - k * 0.3)
				ShipModel._beam(st, Vector3(-w0, y0, z - 0.1), Vector3(w0, y0, z - 0.1), 0.09, Color("6a4428"))
				ShipModel._beam(
					st, Vector3(-w1, y1 + 0.15, z - 0.1), Vector3(w1, y1 + 0.15, z - 0.1), 0.08, Color("6a4428")
				)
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
			ShipModel._beam(st, Vector3(0, dy + 0.9, z), boom, 0.08, Color("6a4428"))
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
			var col := Color(ShipModel.CLOTH) if (i + j) % 2 == 0 else Color(ShipModel.CLOTH).darkened(0.04)
			ShipModel._quad(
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
	st.set_color(Color(ShipModel.CLOTH))
	for p: Vector3 in [top, a, b]:
		st.set_normal(n)
		st.add_vertex(p)
