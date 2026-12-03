class_name BoardView
extends Control
## Draws the themed Congkak board and replays sowing animations.
## Portrait layout: P1's rumah (idx 7) at the bottom, P2's (15) at the top;
## P1 houses 0..6 run down the right column, P2 houses 8..14 run up the left.

signal pit_pressed(idx: int)
signal pit_hovered(idx: int)
signal sfx(kind: String, combo: int)

var board: Array = CongkakLogic.initial_board()
var th: Dictionary = Stages.default_theme()
var mirrored := false
var interactive := true
var playable: Array = []
var hand_pit := -1
var hand_count := 0
var active_pit := -1
var preview: Array = []
var landmark := -1
var skip := false
var show_labels := true
var label_bottom := ""
var label_top := ""
var hand_text := "HAND"
var burnt: Array = []
var hand2_pit := -1
var hand2_count := 0

var _pop := {}
var _flash := {}
var _t := 0.0
var _hover := -1
var _combo := 0
var _glow := GradientTexture2D.new()

func _init() -> void:
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	_glow.width = 128
	_glow.height = 128
	mouse_exited.connect(func(): _hover = -1; pit_hovered.emit(-1))

# ---------------------------------------------------------------- geometry
func _m() -> Dictionary:
	var s := size
	var sh := minf(s.y * 0.11, 78.0)
	var pad := s.y * 0.028
	var top_c := Vector2(s.x * 0.5, pad + sh * 0.5)
	var bot_c := Vector2(s.x * 0.5, s.y - pad - sh * 0.5)
	var gy0 := top_c.y + sh * 0.5 + pad
	var gy1 := bot_c.y - sh * 0.5 - pad
	var rh := (gy1 - gy0) / 7.0
	return {"sw": s.x * 0.58, "sh": sh, "top": top_c, "bot": bot_c, "gy0": gy0, "rh": rh,
		"r": minf(rh * 0.485, s.x * 0.15), "sc": clampf(s.x / 420.0, 0.55, 1.5)}

func pit_center(idx: int) -> Vector2:
	var m := _m()
	if idx == 7:
		return m["bot"]
	if idx == 15:
		return m["top"]
	var row: int
	var right: bool
	if idx < 7:
		row = idx
		right = not mirrored
	else:
		row = 14 - idx
		right = mirrored
	return Vector2(size.x * (0.7 if right else 0.3), m["gy0"] + m["rh"] * (row + 0.5))

func _pit_at(p: Vector2) -> int:
	var r: float = _m()["r"] * 1.15
	for i in range(0, 15):
		if i == 7:
			continue
		if pit_center(i).distance_to(p) <= r:
			return i
	return -1

# ---------------------------------------------------------------- input
func _gui_input(e: InputEvent) -> void:
	if not interactive:
		return
	if e is InputEventMouseMotion:
		var h := _pit_at(e.position)
		if h != _hover:
			_hover = h
			pit_hovered.emit(h)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var i := _pit_at(e.position)
		if i >= 0:
			pit_pressed.emit(i)

func _process(delta: float) -> void:
	_t += delta
	for k in _pop.keys():
		_pop[k] -= delta * 4.0
		if _pop[k] <= 0.0:
			_pop.erase(k)
	for k in _flash.keys():
		_flash[k] -= delta * 1.6
		if _flash[k] <= 0.0:
			_flash.erase(k)
	queue_redraw()

# ---------------------------------------------------------------- animation
func _wait(d: float) -> void:
	if not skip:
		await get_tree().create_timer(d).timeout

func animate(res: Dictionary, speed := 1.0) -> void:
	skip = false
	_combo = 0
	var d := 0.19 / speed
	for st in res["steps"]:
		match st["t"]:
			"pick":
				board[st["pit"]] = 0
				hand_pit = st["pit"]
				hand_count = st["hand"]
				active_pit = -1
				sfx.emit("scoop", 0)
				await _wait(d)
			"drop":
				var pit: int = st["pit"]
				board[pit] += 1
				hand_pit = pit
				hand_count = st["left"]
				active_pit = pit
				_pop[pit] = 1.0
				_combo += 1
				sfx.emit("drop", _combo)
				await _wait(d)
			"relay":
				var pit: int = st["pit"]
				board[pit] = 0
				hand_count = st["hand"]
				sfx.emit("scoop", 0)
				await _wait(d * 1.3)
			"capture":
				var pit: int = st["pit"]
				var store := 7 if pit < 8 else 15
				board[store] += st["amount"]
				board[st["opp"]] = 0
				board[pit] = 0
				_flash[pit] = 1.0
				_flash[st["opp"]] = 1.0
				_flash[store] = 1.0
				sfx.emit("capture", 0)
				await _wait(0.62 / speed)
			"bonus":
				_flash[hand_pit] = 1.0
				sfx.emit("bonus", 0)
				await _wait(0.42 / speed)
	board = res["board"].duplicate()
	hand_pit = -1
	active_pit = -1

# ---------------------------------------------------------------- drawing
func _draw() -> void:
	var m := _m()
	var s := size
	var sc: float = m["sc"]
	var r: float = m["r"]
	var border: Color = th["border"]
	var accent: Color = th["accent"]

	# body
	var body := UI.sbox(th["board2"], border, int(s.x * 0.085), 3)
	body.shadow_color = Color(0, 0, 0, 0.6)
	body.shadow_size = 14
	body.shadow_offset = Vector2(0, 8)
	draw_style_box(body, Rect2(Vector2.ZERO, s))
	_glow.gradient = _glow_gradient()
	draw_texture_rect(_glow, Rect2(Vector2(4, 4), s - Vector2(8, 8)), false)
	var x := 8.0
	while x < s.x - 8.0:
		draw_line(Vector2(x, 10), Vector2(x, s.y - 10), Color(1, 1, 1, 0.022), 1.5)
		x += 7.0
	if landmark >= 0:
		var u := minf(s.x, s.y) * 0.0042
		var origin := s * 0.5 - Vector2(100, 100) * u
		for line in Stages.landmark(landmark):
			var pts := PackedVector2Array()
			for p in line:
				pts.append(origin + p * u)
			draw_polyline(pts, Color(1, 1, 1, 0.1), 2.5)
	draw_line(Vector2(s.x * 0.5, m["gy0"] + 6), Vector2(s.x * 0.5, m["gy0"] + m["rh"] * 7 - 6), Color(1, 1, 1, 0.14), 3.0)

	# stores
	_draw_store(m["top"], m, 15, label_top, true, sc)
	_draw_store(m["bot"], m, 7, label_bottom, false, sc)

	# pits
	for i in range(0, 15):
		if i == 7:
			continue
		var c := pit_center(i)
		_draw_pit(c, r)
		var n: int = board[i]
		var is_burnt: bool = not burnt.is_empty() and burnt[i]
		if is_burnt:
			draw_circle(c, r, Color(0.02, 0.01, 0.01, 0.82))
			var q := r * 0.45
			draw_line(c + Vector2(-q, -q), c + Vector2(q, q), Color(0.55, 0.2, 0.1, 0.9), 3.0)
			draw_line(c + Vector2(-q, q), c + Vector2(q, -q), Color(0.55, 0.2, 0.1, 0.9), 3.0)
		else:
			_draw_seeds(c, r * 0.8, r * 0.8, n, r * 0.2, 1.0 + 0.35 * _pop.get(i, 0.0), i)
		var right := c.x > s.x * 0.5
		var bx := c.x + (-1.0 if right else 1.0) * (r + 15.0 * sc)
		draw_string(App.f_xbold, Vector2(bx - 15, c.y + 6.0 * sc), "x" if is_burnt else str(n), HORIZONTAL_ALIGNMENT_CENTER, 30,
			int(15.0 * sc), (Color("fde68a") if i < 7 else Color(1, 1, 1, 0.8)))
		if i in playable:
			var pulse := 0.5 + 0.5 * sin(_t * 5.0)
			draw_circle(c, r * 1.2, Color(accent.r, accent.g, accent.b, 0.1 + 0.08 * pulse))
			draw_arc(c, r * 1.07 + pulse * 2.0, 0, TAU, 48, Color(accent.r, accent.g, accent.b, 0.6 + 0.4 * pulse), 3.0)
		if i == _hover and interactive and i in playable:
			draw_arc(c, r * 1.18, 0, TAU, 48, Color.WHITE, 2.0)
		if i == active_pit:
			draw_circle(c, r, Color(accent.r, accent.g, accent.b, 0.28))
		if _flash.has(i):
			var f: float = _flash[i]
			draw_arc(c, r * (1.0 + (1.0 - f) * 0.9), 0, TAU, 48, Color(1, 1, 1, f), 3.0)

	# path preview
	for pi in preview:
		var pc := pit_center(pi)
		draw_circle(pc, r * 0.2, Color(1, 1, 1, 0.85))
		draw_arc(pc, r * 0.32, 0, TAU, 24, Color(accent.r, accent.g, accent.b, 0.9), 2.0)

	# sowing hands (second hand only during the simultaneous opening)
	_draw_hand(hand_pit, hand_count, Color("fcd34d"), Color("451a03"), r)
	_draw_hand(hand2_pit, hand2_count, Color("67e8f9"), Color("083344"), r)

func _draw_hand(pit: int, count: int, fill: Color, ink: Color, r: float) -> void:
	if pit < 0:
		return
	var hp := pit_center(pit) + Vector2(r * 0.15, -r * 1.25)
	draw_circle(hp + Vector2(0, 3), r * 0.62, Color(0, 0, 0, 0.45))
	draw_circle(hp, r * 0.6, fill)
	draw_arc(hp, r * 0.6, 0, TAU, 32, Color.WHITE, 2.5)
	draw_string(App.f_xbold, hp + Vector2(-r, r * 0.22), str(count), HORIZONTAL_ALIGNMENT_CENTER, r * 2, int(r * 0.75), ink)

func _glow_gradient() -> Gradient:
	var g := Gradient.new()
	var b1: Color = th["board1"]
	var b3: Color = th["board3"]
	g.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
	g.colors = PackedColorArray([Color(b1.r, b1.g, b1.b, 0.95), Color(b1.r, b1.g, b1.b, 0.25), Color(b3.r, b3.g, b3.b, 0.0)])
	return g

func _draw_pit(c: Vector2, r: float) -> void:
	draw_circle(c + Vector2(0, r * 0.08), r * 1.05, Color(0, 0, 0, 0.5))
	var p1: Color = th["pit1"]
	var p3: Color = th["pit3"]
	for i in 6:
		var f := float(i) / 5.0
		draw_circle(c + Vector2(-r * 0.14, -r * 0.16) * f, r * (1.0 - f * 0.78), p3.lerp(p1, f))
	var b: Color = th["border"]
	draw_arc(c, r, 0, TAU, 48, Color(b.r, b.g, b.b, 0.55), 2.0)

func _draw_store(c: Vector2, m: Dictionary, idx: int, label: String, top: bool, sc: float) -> void:
	var w: float = m["sw"]
	var h: float = m["sh"]
	var rect := Rect2(c - Vector2(w, h) * 0.5, Vector2(w, h))
	var st := UI.sbox(th["pit2"], th["border"], int(h * 0.5), 3)
	st.shadow_color = Color(0, 0, 0, 0.5)
	st.shadow_size = 6
	draw_style_box(st, rect)
	draw_style_box(UI.sbox(Color(th["pit1"].r, th["pit1"].g, th["pit1"].b, 0.75), Color(0, 0, 0, 0), int(h * 0.42), 0),
		Rect2(rect.position + Vector2(6, 6), rect.size - Vector2(12, 12)))
	var n: int = board[idx]
	_draw_seeds(c, w * 0.42, h * 0.36, n, h * 0.14, 1.0 + 0.25 * _pop.get(idx, 0.0), idx)
	if _flash.has(idx):
		var f: float = _flash[idx]
		draw_style_box(UI.sbox(Color(1, 1, 1, 0.0), Color(1, 1, 1, f), int(h * 0.5), 3), rect.grow(f * 6.0))
	var fs := int(30.0 * sc)
	var count_col: Color = th["accent2"] if not top else Color.WHITE
	var count_x := rect.position.x + 12.0 if not top else rect.end.x - 12.0 - 56.0
	_chip(Rect2(count_x - 4, c.y - fs * 0.62, 64, fs * 1.2))
	draw_string(App.f_display, Vector2(count_x, c.y + fs * 0.34), str(n), HORIZONTAL_ALIGNMENT_CENTER, 56, fs, count_col)
	if show_labels and label != "":
		var lw := 84.0 * sc
		var lx := rect.end.x - lw - 10.0 if not top else rect.position.x + 10.0
		_chip(Rect2(lx, c.y - 9.0 * sc, lw, 18.0 * sc))
		draw_string(App.f_bold, Vector2(lx, c.y + 4.0 * sc), label, HORIZONTAL_ALIGNMENT_CENTER, lw, int(9.5 * sc), Color(1, 1, 1, 0.85))

func _chip(r: Rect2) -> void:
	draw_style_box(UI.sbox(Color(0.05, 0.03, 0.02, 0.82), Color(0, 0, 0, 0), int(r.size.y * 0.5), 0), r)

func _draw_seeds(c: Vector2, rx: float, ry: float, n: int, base_sr: float, pop: float, salt: int) -> void:
	if n <= 0:
		return
	var shown := mini(n, 70)
	var sr := minf(base_sr, sqrt(PI * rx * ry * 0.55 / (shown * PI * 1.35)))
	var ex := maxf(rx - sr, 1.0)
	var ey := maxf(ry - sr, 1.0)
	var sm: Color = th["seed_main"]
	var sl: Color = th["seed_light"]
	var sd: Color = th["seed_dark"]
	for i in shown:
		var rad := sqrt((i + 0.5) / shown)
		var a := i * 2.39996323 + salt * 1.7
		var p := c + Vector2(cos(a) * ex * rad, sin(a) * ey * rad)
		var q := sr * pop
		draw_circle(p + Vector2(0, q * 0.28), q, Color(0, 0, 0, 0.38))
		draw_circle(p, q, sd)
		draw_circle(p, q * 0.84, sm)
		draw_circle(p + Vector2(-q * 0.28, -q * 0.3), q * 0.3, Color(sl.r, sl.g, sl.b, 0.9))
