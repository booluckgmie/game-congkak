class_name SplashScreen
extends Screen

var _bar: ProgressBar
var _loading: Label
var _form: Control
var _loader_box: Control
var _name_edit: LineEdit
var _avatar_btns: Array[Button] = []
var _sel_avatar := 0
var _gen := 0

func _ready() -> void:
	var root := VBoxContainer.new()
	UI.fill(root)
	root.offset_left = 26
	root.offset_right = -26
	root.offset_top = 22
	root.offset_bottom = -22
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_END
	top.add_child(UI.lang_toggle())
	root.add_child(top)

	var hero := VBoxContainer.new()
	hero.alignment = BoxContainer.ALIGNMENT_CENTER
	hero.add_theme_constant_override("separation", 4)
	root.add_child(hero)
	var star := Emblem.new()
	star.kind = 20
	star.float_anim = true
	star.custom_minimum_size = Vector2(110, 110)
	star.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hero.add_child(star)
	hero.add_child(UI.tl("tagline", 13, Color("fbbf24"), "bold", HORIZONTAL_ALIGNMENT_CENTER))
	hero.add_child(UI.lbl("CONGKAK", 58, Color("fde68a"), "display", HORIZONTAL_ALIGNMENT_CENTER))
	hero.add_child(UI.lbl("NUSANTARA", 36, Color("f59e0b"), "display", HORIZONTAL_ALIGNMENT_CENTER))

	root.add_child(UI.spacer(0, true))

	_loader_box = VBoxContainer.new()
	_loader_box.add_theme_constant_override("separation", 10)
	root.add_child(_loader_box)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.custom_minimum_size = Vector2(0, 14)
	_bar.add_theme_stylebox_override("background", UI.sbox(Color(0.05, 0.03, 0.02, 0.9), Color("92400e"), 99, 1))
	_bar.add_theme_stylebox_override("fill", UI.sbox(Color("fbbf24"), Color(0, 0, 0, 0), 99, 0))
	_loader_box.add_child(_bar)
	_loading = UI.lbl("", 14, Color(0.99, 0.91, 0.55, 0.85), "body", HORIZONTAL_ALIGNMENT_CENTER)
	_loader_box.add_child(_loading)

	_form = _build_form()
	_form.visible = false
	root.add_child(_form)

	root.add_child(UI.spacer(0, true))
	root.add_child(UI.tl("footer", 12, Color(0.99, 0.83, 0.3, 0.5), "body", HORIZONTAL_ALIGNMENT_CENTER))

func _build_form() -> Control:
	var p := UI.panel(Color(0.05, 0.03, 0.02, 0.8), Color("f59e0b", 0.45), 28, 2)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(UI.tl("reg_title", 24, Color("fcd34d"), "display", HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.tl("reg_sub", 13, Color(0.99, 0.91, 0.55, 0.75), "body", HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.tl("reg_name", 11, Color("fbbf24"), "xbold"))
	_name_edit = LineEdit.new()
	_name_edit.max_length = 18
	_name_edit.placeholder_text = App.t("reg_placeholder")
	_name_edit.custom_minimum_size = Vector2(0, 50)
	_name_edit.add_theme_font_override("font", App.f_bold)
	_name_edit.add_theme_font_size_override("font_size", 18)
	_name_edit.add_theme_color_override("font_color", UI.CREAM)
	_name_edit.add_theme_color_override("font_placeholder_color", Color(0.98, 0.75, 0.14, 0.4))
	var le := UI.sbox(Color("451a03", 0.7), Color("f59e0b", 0.5), 18, 2)
	_name_edit.add_theme_stylebox_override("normal", le)
	_name_edit.add_theme_stylebox_override("focus", UI.sbox(Color("451a03", 0.8), Color("fcd34d"), 18, 2))
	v.add_child(_name_edit)
	v.add_child(UI.tl("reg_avatar", 11, Color("fbbf24"), "xbold"))
	var grid := HBoxContainer.new()
	grid.add_theme_constant_override("separation", 8)
	v.add_child(grid)
	for i in App.AVATAR_COUNT:
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 92)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var inner := VBoxContainer.new()
		UI.fill(inner)
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var e := Emblem.new()
		e.kind = i
		e.framed = false
		e.custom_minimum_size = Vector2(0, 48)
		inner.add_child(e)
		inner.add_child(UI.tl("av_%d" % i, 10, Color("fde68a"), "bold", HORIZONTAL_ALIGNMENT_CENTER))
		b.add_child(inner)
		b.pressed.connect(func(): _pick(i))
		grid.add_child(b)
		_avatar_btns.append(b)
	var go := UI.tbtn("reg_cta", Color("f59e0b"), Color("fde047"), 20, Color("1c0a00"), 22)
	go.custom_minimum_size = Vector2(0, 58)
	go.pressed.connect(_start)
	v.add_child(go)
	return p

func _pick(i: int) -> void:
	_sel_avatar = i
	for k in _avatar_btns.size():
		var on := k == i
		UI.style_button(_avatar_btns[k], Color("f59e0b", 0.25) if on else Color(0.05, 0.03, 0.02, 0.6),
			Color("fbbf24") if on else Color("92400e", 0.5), 20)
	App.sfx("tap")

func _start() -> void:
	var n := _name_edit.text.strip_edges()
	App.player_name = n if n != "" else App.t("default_player")
	App.avatar = _sel_avatar
	App.save()
	App.sfx("bonus")
	main.go("hub")

func enter() -> void:
	main.fade_theme(Stages.default_theme(), 0.6)
	_gen += 1
	var gen := _gen
	_form.visible = false
	_loader_box.visible = true
	_pick(App.avatar)
	_name_edit.text = App.player_name
	var msgs := ["loading_1", "loading_2", "loading_3"]
	for i in 3:
		_loading.text = App.t(msgs[i])
		var tw := create_tween()
		tw.tween_property(_bar, "value", float(i + 1) / 3.0, 0.45)
		await tw.finished
		if gen != _gen:
			return
	await get_tree().create_timer(0.2).timeout
	if gen != _gen:
		return
	if App.player_name == "":
		_loader_box.visible = false
		_form.visible = true
	else:
		main.go("hub")

func exit() -> void:
	_gen += 1
