class_name ResIcon
extends Control
## Petit dessin d'une ressource (1.4.3) : épi de blé pour la nourriture, bûche, pierre, minerai, pièces d'or,
## lingot, sac, bol, pain, poisson, viande, légume, seau, tonneau, fiole, tissu, outil, caisse… Dessiné en code
## (traits sombres, aplats), couleur tirée de la forme des tas (ItemShapes) : aucun fichier image.

const INK := Color("1e1a24")
const EARS := ["food", "wheat", "barley", "hops", "flax", "hemp", "reed", "straw", "flax_seed"]
const ROCKS := {"stone": "8a8a88", "cut_stone": "a8a8a0", "dirt": "7a5434", "sand": "d8c48a", "clay": "b0623a"}
const ORES := {"iron_ore": "c08a6a", "gold_ore": "e8c040", "coal": "303034", "charcoal": "404040"}

var item: String = ""
var _kind: String = "crate"
var _col: Color = Color("8a6a4a")


static func make(id: String, px: float = 34.0) -> ResIcon:
	var i := ResIcon.new()
	i.set_item(id)
	i.custom_minimum_size = Vector2(px, px)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i


func set_item(id: String) -> void:
	item = id
	var k := _kind_of(id)
	_kind = k[0]
	_col = k[1]
	queue_redraw()


## [dessin, couleur] d'une ressource.
static func _kind_of(id: String) -> Array:
	if EARS.has(id):
		return ["ear", Color("e0b84a")]
	if id in ["log", "beam"]:
		return ["log", Color("8a5a32")]
	if id == "plank":
		return ["planks", Color("c09060")]
	if ROCKS.has(id):
		return ["rock", Color(ROCKS[id])]
	if id in ["brick", "roof_tile"]:
		return ["brick", Color("b0523a")]
	if ORES.has(id):
		return ["ore", Color(ORES[id])]
	if id == "gold":
		return ["coins", Color("e8c040")]
	var s := ItemShapes.kind_of(id)
	var hex := str(s[1])
	var c := Color(hex) if hex != "" else Color("8a6a4a")
	var shape := str(s[0])
	var map := {
		"bar": "ingot",
		"pie": "bowl",
		"sausage": "meat",
		"small": "veg",
		"carrot": "veg",
		"pumpkin": "veg",
		"mushroom": "veg",
		"herb": "veg",
		"jug": "bucket",
		"pot": "bottle",
		"vial": "bottle",
		"folded": "cloth",
		"bolt": "cloth",
		"hide": "cloth",
		"pane": "cloth",
		"spear": "tool",
		"sword": "tool",
		"gun": "tool",
		"coil": "coil",
		"wheel": "wheel",
		"block": "wheel",
		"candle": "bottle"
	}
	shape = str(map.get(shape, shape))
	if shape == "tool" and hex == "":
		c = Color("9a9ea6")
	return [shape, c]


func _draw() -> void:
	var s := minf(size.x, size.y)
	var o := (size - Vector2(s, s)) / 2.0
	var k := s / 32.0  # dessin sur une grille de 32
	var c := _col
	var d := c.darkened(0.35)
	var w := maxf(1.0, 1.6 * k)
	match _kind:
		"ear":
			draw_line(o + Vector2(16, 30) * k, o + Vector2(16, 6) * k, Color("8a6a2a"), 2.0 * k)
			for i in 5:
				var y := 8.0 + i * 4.2
				for sd: float in [-1.0, 1.0]:
					_oval(o + Vector2(16 + sd * 4.0, y) * k, Vector2(3.6, 2.4) * k, c, sd * 0.6)
			_oval(o + Vector2(16, 5) * k, Vector2(2.2, 3.4) * k, c, 0.0)
		"log":
			_rect(o + Vector2(3, 10) * k, Vector2(22, 12) * k, c)
			draw_circle(o + Vector2(25, 16) * k, 7.0 * k, Color("d8b080"))
			draw_arc(o + Vector2(25, 16) * k, 7.0 * k, 0, TAU, 20, INK, w)
			draw_arc(o + Vector2(25, 16) * k, 3.5 * k, 0, TAU, 14, Color("a07040"), w * 0.7)
		"planks":
			for i in 3:
				_rect(o + Vector2(4, 7 + i * 7) * k, Vector2(24, 6) * k, c.lightened(0.05 * i))
		"rock":
			_poly(
				o,
				k,
				[Vector2(4, 24), Vector2(7, 12), Vector2(15, 7), Vector2(25, 10), Vector2(29, 22), Vector2(20, 27)],
				c
			)
			draw_line(o + Vector2(15, 7) * k, o + Vector2(17, 18) * k, d, w)
		"brick":
			_rect(o + Vector2(3, 8) * k, Vector2(13, 7) * k, c)
			_rect(o + Vector2(16, 8) * k, Vector2(13, 7) * k, c)
			_rect(o + Vector2(9, 15) * k, Vector2(14, 7) * k, c.darkened(0.1))
		"ore":
			_poly(
				o,
				k,
				[Vector2(4, 24), Vector2(7, 11), Vector2(16, 6), Vector2(26, 10), Vector2(29, 23), Vector2(18, 28)],
				Color("6a6a6e")
			)
			for p: Vector2 in [Vector2(11, 15), Vector2(19, 12), Vector2(21, 21), Vector2(13, 22)]:
				draw_circle(o + p * k, 2.4 * k, c)
		"coins":
			for i in 3:
				var p := o + Vector2(16, 24 - i * 5) * k
				_oval(p, Vector2(10, 4) * k, c.darkened(0.08 * (2 - i)), 0.0)
			draw_string(
				ThemeDB.fallback_font, o + Vector2(12.5, 17.5) * k, "¤", HORIZONTAL_ALIGNMENT_LEFT, -1, int(9 * k), d
			)
		"ingot":
			_poly(o, k, [Vector2(5, 23), Vector2(9, 13), Vector2(23, 13), Vector2(27, 23)], c)
			draw_line(o + Vector2(9, 13) * k, o + Vector2(23, 13) * k, c.lightened(0.4), w)
		"sack":
			_poly(o, k, [Vector2(9, 9), Vector2(23, 9), Vector2(27, 26), Vector2(5, 26)], c)
			draw_line(o + Vector2(10, 11) * k, o + Vector2(22, 11) * k, d, w * 1.5)
		"bowl":
			_poly(o, k, [Vector2(4, 15), Vector2(28, 15), Vector2(23, 25), Vector2(9, 25)], Color("8a5a32"))
			_oval(o + Vector2(16, 15) * k, Vector2(12, 3.5) * k, c, 0.0)
		"loaf":
			_oval(o + Vector2(16, 19) * k, Vector2(12, 7) * k, c, 0.0)
			for x: float in [11.0, 16.0, 21.0]:
				draw_line(o + Vector2(x - 1, 15) * k, o + Vector2(x + 1, 21) * k, d, w)
		"fish":
			_oval(o + Vector2(14, 16) * k, Vector2(10, 5) * k, c, 0.0)
			_poly(o, k, [Vector2(23, 16), Vector2(30, 10), Vector2(30, 22)], c)
			draw_circle(o + Vector2(8, 15) * k, 1.4 * k, INK)
		"meat":
			_oval(o + Vector2(14, 15) * k, Vector2(10, 8) * k, c, 0.4)
			draw_line(o + Vector2(20, 20) * k, o + Vector2(28, 27) * k, Color("efe6d4"), 3.0 * k)
		"veg":
			_oval(o + Vector2(16, 18) * k, Vector2(9, 8) * k, c, 0.0)
			draw_line(o + Vector2(16, 10) * k, o + Vector2(19, 4) * k, Color("5a8a3a"), 2.0 * k)
		"bucket", "barrel":
			_poly(o, k, [Vector2(8, 7), Vector2(24, 7), Vector2(22, 27), Vector2(10, 27)], Color("8a6a46"))
			_oval(o + Vector2(16, 8) * k, Vector2(8, 2.5) * k, c, 0.0)
			draw_line(o + Vector2(9, 14) * k, o + Vector2(23, 14) * k, INK, w)
			draw_line(o + Vector2(10, 22) * k, o + Vector2(22, 22) * k, INK, w)
		"bottle":
			_rect(o + Vector2(13, 4) * k, Vector2(6, 7) * k, c.lightened(0.2))
			_oval(o + Vector2(16, 20) * k, Vector2(8, 9) * k, c, 0.0)
		"cloth":
			_rect(o + Vector2(5, 9) * k, Vector2(22, 15) * k, c)
			draw_line(o + Vector2(5, 15) * k, o + Vector2(27, 15) * k, d, w)
		"tool":
			draw_line(o + Vector2(8, 27) * k, o + Vector2(22, 9) * k, Color("80583a"), 3.0 * k)
			_poly(o, k, [Vector2(17, 5), Vector2(28, 9), Vector2(25, 14), Vector2(15, 10)], c)
		"coil":
			draw_arc(o + Vector2(16, 16) * k, 9.0 * k, 0, TAU, 24, c, 4.0 * k)
			draw_arc(o + Vector2(16, 16) * k, 4.5 * k, 0, TAU, 16, c.darkened(0.2), 3.0 * k)
		"wheel":
			_oval(o + Vector2(16, 18) * k, Vector2(12, 7) * k, c, 0.0)
			_poly(o, k, [Vector2(16, 18), Vector2(28, 18), Vector2(26, 13)], c.darkened(0.15))
		_:
			_rect(o + Vector2(6, 9) * k, Vector2(20, 16) * k, Color("9a7048"))
			draw_line(o + Vector2(6, 9) * k, o + Vector2(26, 25) * k, INK, w)
			draw_line(o + Vector2(26, 9) * k, o + Vector2(6, 25) * k, INK, w)


func _rect(p: Vector2, sz: Vector2, c: Color) -> void:
	draw_rect(Rect2(p, sz), c)
	draw_rect(Rect2(p, sz), INK, false, maxf(1.0, sz.length() / 22.0))


func _poly(o: Vector2, k: float, pts: Array, c: Color) -> void:
	var pp := PackedVector2Array()
	for p: Vector2 in pts:
		pp.append(o + p * k)
	draw_colored_polygon(pp, c)
	pp.append(pp[0])
	draw_polyline(pp, INK, maxf(1.0, 1.4 * k))


func _oval(center: Vector2, r: Vector2, c: Color, tilt: float) -> void:
	var pp := PackedVector2Array()
	for i in 18:
		var a := TAU * i / 18.0
		pp.append(center + Vector2(cos(a) * r.x, sin(a) * r.y).rotated(tilt))
	draw_colored_polygon(pp, c)
	pp.append(pp[0])
	draw_polyline(pp, INK, maxf(1.0, r.length() / 6.0))
