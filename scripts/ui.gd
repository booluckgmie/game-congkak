class_name UI
extends RefCounted
## Small helpers for building styled controls in code.

const GOLD := Color("f59e0b")
const GOLD_LIGHT := Color("fde68a")
const CREAM := Color("fef3c7")
const DARK := Color("0c0a09")

static func sbox(bg: Color, border := Color(0, 0, 0, 0), radius := 16, bw := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.anti_aliasing = true
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

static func font_for(kind: String) -> Font:
	match kind:
		"display": return App.f_display
		"bold": return App.f_bold
		"xbold": return App.f_xbold
	return App.f_body

static func lbl(text: String, size := 16, color := CREAM, kind := "body", align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_override("font", font_for(kind))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

## Translated label: re-reads App.t(key) on UI.refresh_tr().
static func tl(key: String, size := 16, color := CREAM, kind := "body", align := HORIZONTAL_ALIGNMENT_LEFT, args: Array = []) -> Label:
	var l := lbl(App.t(key, args), size, color, kind, align)
	l.set_meta("tr", key)
	l.set_meta("tr_args", args)
	return l

static func dyn(cb: Callable, size := 16, color := CREAM, kind := "body", align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := lbl(cb.call(), size, color, kind, align)
	l.set_meta("tr_cb", cb)
	return l

static func refresh_tr(n: Node) -> void:
	if n.has_meta("tr_cb"):
		n.set("text", (n.get_meta("tr_cb") as Callable).call())
	elif n.has_meta("tr"):
		n.set("text", App.t(n.get_meta("tr"), n.get_meta("tr_args", [])))
	for c in n.get_children():
		refresh_tr(c)

static func style_button(b: Button, bg: Color, border: Color, radius := 18, fg := CREAM, size := 16, kind := "bold") -> void:
	b.add_theme_stylebox_override("normal", sbox(bg, border, radius, 2))
	b.add_theme_stylebox_override("hover", sbox(bg.lightened(0.12), border, radius, 2))
	b.add_theme_stylebox_override("pressed", sbox(bg.darkened(0.18), border, radius, 2))
	b.add_theme_stylebox_override("disabled", sbox(bg.darkened(0.4), border.darkened(0.5), radius, 2))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, fg)
	b.add_theme_color_override("font_disabled_color", fg.darkened(0.5))
	b.add_theme_font_override("font", font_for(kind))
	b.add_theme_font_size_override("font_size", size)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

static func btn(text: String, bg: Color, border: Color, size := 16, fg := CREAM, radius := 18) -> Button:
	var b := Button.new()
	b.text = text
	style_button(b, bg, border, radius, fg, size)
	return b

static func tbtn(key: String, bg: Color, border: Color, size := 16, fg := CREAM, radius := 18) -> Button:
	var b := btn(App.t(key), bg, border, size, fg, radius)
	b.set_meta("tr", key)
	return b

static func panel(bg: Color, border := Color(0, 0, 0, 0), radius := 22, bw := 1) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox(bg, border, radius, bw))
	return p

static func fill(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

static func spacer(h := 0, expand := false) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if expand:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c

## Card-style button: emblem on the left, title + subtitle (translated keys) on the right.
static func card_button(kind: int, title_key: String, sub_key: String, bg: Color, border: Color, tint: Color) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 76)
	style_button(b, bg, border, 24)
	var m := MarginContainer.new()
	fill(m)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s in ["left", "right"]:
		m.add_theme_constant_override("margin_" + s, 14)
	for s in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 8)
	b.add_child(m)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(h)
	var e := Emblem.new()
	e.kind = kind
	e.tint = tint
	e.custom_minimum_size = Vector2(52, 52)
	e.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(e)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	v.add_child(tl(title_key, 19, Color.WHITE, "display"))
	var sub := tl(sub_key, 12, tint.lightened(0.5), "body")
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sub)
	h.add_child(lbl(">", 26, tint.lightened(0.4), "xbold"))
	return b

static func lang_toggle(size := 11) -> PanelContainer:
	var p := panel(Color(0.05, 0.03, 0.02, 0.85), GOLD.darkened(0.3), 99, 1)
	p.add_theme_stylebox_override("panel", sbox(Color(0.05, 0.03, 0.02, 0.85), GOLD.darkened(0.3), 99, 1))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 2)
	p.add_child(h)
	var btns := {}
	for l in ["BM", "EN"]:
		var b := Button.new()
		b.text = l
		b.custom_minimum_size = Vector2(44, 30)
		btns[l] = b
		h.add_child(b)
		b.pressed.connect(func(): App.set_lang(l))
	var restyle := func():
		for l in btns:
			var on: bool = l == App.lang
			style_button(btns[l], GOLD if on else Color(0, 0, 0, 0), Color(0, 0, 0, 0), 99, DARK if on else GOLD_LIGHT, size, "xbold")
	restyle.call()
	App.lang_changed.connect(restyle)
	return p
