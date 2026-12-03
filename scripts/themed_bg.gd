class_name ThemedBG
extends Control
## Full-screen gradient + songket dot lattice that follows a theme dictionary.

var th: Dictionary = Stages.default_theme()
var _drift := 0.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_th(d: Dictionary) -> void:
	th = d
	queue_redraw()

func _process(delta: float) -> void:
	_drift = fmod(_drift + delta * 3.0, 24.0)
	queue_redraw()

func _draw() -> void:
	var s := size
	var top: Color = th["bg_top"]
	var mid: Color = th["bg_mid"]
	var bot: Color = th["bg_bot"]
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(s.x, 0), Vector2(s.x, s.y * 0.5), Vector2(0, s.y * 0.5)]),
		PackedColorArray([top, top, mid, mid]))
	draw_polygon(PackedVector2Array([Vector2(0, s.y * 0.5), Vector2(s.x, s.y * 0.5), Vector2(s.x, s.y), Vector2(0, s.y)]),
		PackedColorArray([mid, mid, bot, bot]))
	var acc: Color = th["accent"]
	var dot := Color(acc.r, acc.g, acc.b, 0.09)
	var row := 0
	var y := -24.0 + _drift
	while y < s.y + 24.0:
		var off := 12.0 if row % 2 == 1 else 0.0
		var x := off
		while x < s.x + 24.0:
			draw_circle(Vector2(x, y), 1.3, dot)
			x += 24.0
		y += 24.0
		row += 1
	# soft vignette
	var v := Color(0, 0, 0, 0.35)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(s.x, 0), Vector2(s.x, s.y * 0.18), Vector2(0, s.y * 0.18)]),
		PackedColorArray([v, v, Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))
	draw_polygon(PackedVector2Array([Vector2(0, s.y * 0.82), Vector2(s.x, s.y * 0.82), Vector2(s.x, s.y), Vector2(0, s.y)]),
		PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), v, v]))
