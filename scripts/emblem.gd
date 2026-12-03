class_name Emblem
extends Control
## Vector icons: heritage avatars (0-3), mode icons (10-12), songket star (20), initial badge (-1).

var kind := 0
var tint := Color("f59e0b")
var framed := true
var initial := ""
var float_anim := false
var _t := 0.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if float_anim:
		_t += delta
		queue_redraw()

func _draw() -> void:
	var s := minf(size.x, size.y)
	var c := size * 0.5
	if float_anim:
		c.y += sin(_t * 2.0) * s * 0.05
	if framed:
		var sb := UI.sbox(Color(tint.r * 0.28, tint.g * 0.28, tint.b * 0.28, 0.95), tint.lightened(0.15), int(s * 0.3), 2)
		draw_style_box(sb, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)))
	var r := s * 0.3
	var col := tint.lightened(0.45)
	match kind:
		0: _hibiscus(c, r, col)
		1: _wau(c, r, col)
		2: _keris(c, r, col)
		3: _crown(c, r, col)
		10: _dice(c, r, col)
		11: _pin(c, r, col)
		12: _people(c, r, col)
		20: _star(c, r * 1.35, col)
		_:
			if initial != "":
				draw_string(App.f_display, c + Vector2(-s * 0.5, s * 0.17), initial, HORIZONTAL_ALIGNMENT_CENTER, s, int(s * 0.5), col)

func _hibiscus(c: Vector2, r: float, col: Color) -> void:
	for i in 5:
		var a := -PI / 2 + i * TAU / 5
		var pts := PackedVector2Array()
		for k in 12:
			var u := float(k) / 12.0 * TAU
			var local := Vector2(cos(u) * r * 0.42, sin(u) * r * 0.7 + r * 0.62)
			pts.append(c + local.rotated(a + PI / 2))
		draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.85))
	draw_circle(c, r * 0.28, Color("fde047"))
	draw_circle(c, r * 0.12, Color("b45309"))

func _wau(c: Vector2, r: float, col: Color) -> void:
	var bg := Color(tint.r * 0.28, tint.g * 0.28, tint.b * 0.28)
	draw_circle(c, r * 1.1, col)
	draw_circle(c + Vector2(r * 0.42, -r * 0.1), r * 0.88, bg)
	draw_line(c + Vector2(-r * 0.2, r * 0.95), c + Vector2(r * 0.05, r * 1.5), col, 2.5)
	draw_line(c + Vector2(-r * 0.4, r * 0.8), c + Vector2(-r * 0.7, r * 1.35), col, 2.5)

func _keris(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 11:
		var y := -r * 1.25 + i * (r * 2.2 / 10.0)
		pts.append(c + Vector2(sin(i * 1.3) * r * 0.22, y))
	draw_polyline(pts, col, 3.5)
	draw_line(c + Vector2(-r * 0.5, r * 0.95), c + Vector2(r * 0.5, r * 0.95), col, 3.0)
	draw_line(c + Vector2(0, r * 0.95), c + Vector2(0, r * 1.4), Color("fde047"), 4.0)

func _crown(c: Vector2, r: float, col: Color) -> void:
	var p := PackedVector2Array([c + Vector2(-r, r * 0.7), c + Vector2(-r, -r * 0.5), c + Vector2(-r * 0.5, 0), c + Vector2(0, -r * 0.85),
		c + Vector2(r * 0.5, 0), c + Vector2(r, -r * 0.5), c + Vector2(r, r * 0.7)])
	draw_colored_polygon(p, col)
	draw_rect(Rect2(c + Vector2(-r, r * 0.45), Vector2(r * 2, r * 0.3)), Color("fde047"))

func _dice(c: Vector2, r: float, col: Color) -> void:
	draw_style_box(UI.sbox(Color(0, 0, 0, 0), col, int(r * 0.35), 3), Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0))
	for o in [Vector2(-1, -1), Vector2(1, -1), Vector2(0, 0), Vector2(-1, 1), Vector2(1, 1)]:
		draw_circle(c + o * r * 0.5, r * 0.14, col)

func _pin(c: Vector2, r: float, col: Color) -> void:
	draw_circle(c + Vector2(0, -r * 0.25), r * 0.7, col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.6, r * 0.1), c + Vector2(r * 0.6, r * 0.1), c + Vector2(0, r * 1.15)]), col)
	draw_circle(c + Vector2(0, -r * 0.25), r * 0.28, Color(0, 0, 0, 0.6))

func _people(c: Vector2, r: float, col: Color) -> void:
	for sx in [-1.0, 1.0]:
		draw_circle(c + Vector2(sx * r * 0.55, -r * 0.45), r * 0.34, col)
		draw_circle(c + Vector2(sx * r * 0.55, r * 0.55), r * 0.58, col)

func _star(c: Vector2, r: float, col: Color) -> void:
	var base := [Vector2(0, -28), Vector2(8, -8), Vector2(28, 0), Vector2(8, 8), Vector2(0, 28), Vector2(-8, 8), Vector2(-28, 0), Vector2(-8, -8)]
	var pts := PackedVector2Array()
	for v in base:
		pts.append(c + v * (r / 28.0))
	draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.28))
	draw_polyline(pts + PackedVector2Array([pts[0]]), col, 2.0)
	draw_arc(c, r * 0.36, 0, TAU, 32, Color("fde047"), 2.5)
	draw_circle(c, r * 0.11, Color("fde047"))
