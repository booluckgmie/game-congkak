class_name StoryScreen
extends Screen

var _list: VBoxContainer
var _pill: Label
var _ai: Label

func _ready() -> void:
	var root := VBoxContainer.new()
	UI.fill(root)
	root.offset_left = 18
	root.offset_right = -18
	root.offset_top = 16
	root.offset_bottom = -16
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	root.add_child(top)
	var back := UI.tbtn("back", Color(0.05, 0.03, 0.02, 0.85), Color("d97706", 0.5), 14)
	back.custom_minimum_size = Vector2(88, 40)
	back.pressed.connect(func(): App.sfx("tap"); main.go("hub"))
	top.add_child(back)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 0)
	top.add_child(tv)
	tv.add_child(UI.tl("story_head", 22, Color("fde68a"), "display", HORIZONTAL_ALIGNMENT_CENTER))
	tv.add_child(UI.tl("story_sub", 11, Color("fcd34d", 0.75), "body", HORIZONTAL_ALIGNMENT_CENTER))
	top.add_child(UI.lang_toggle())

	_list = VBoxContainer.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	root.add_child(_list)

	var foot := HBoxContainer.new()
	root.add_child(foot)
	_ai = UI.lbl("", 12, Color("fcd34d", 0.8), "bold")
	_ai.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_ai)
	_pill = UI.lbl("", 13, Color("fde68a"), "xbold")
	foot.add_child(_pill)
	App.lang_changed.connect(func(): if visible: _rebuild())

func enter() -> void:
	main.fade_theme(Stages.default_theme(), 0.8)
	_rebuild()

func _rebuild() -> void:
	for c in _list.get_children():
		c.queue_free()
	for i in Stages.LIST.size():
		_list.add_child(_card(i))
	_ai.text = App.t("story_ai", [App.t("diff_" + App.difficulty)])
	_pill.text = "%d/5" % App.completed.size()

func _card(i: int) -> Control:
	var st: Dictionary = Stages.LIST[i]
	var th := Stages.theme_of(i)
	var id: int = st["id"]
	var locked := id > App.unlocked
	var done := App.completed.has(id)
	var loc: Dictionary = st[App.lang]
	var acc: Color = th["accent"]
	var b := Button.new()
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 92)
	var bg: Color = th["board2"]
	UI.style_button(b, Color(bg.r, bg.g, bg.b, 0.55 if locked else 0.92), th["border"] if not locked else Color(0.4, 0.4, 0.4, 0.5), 24)
	b.disabled = false
	var m := MarginContainer.new()
	UI.fill(m)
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
	e.kind = -1
	e.initial = "?" if locked else st["initial"]
	e.tint = Color(0.5, 0.5, 0.5) if locked else acc
	e.custom_minimum_size = Vector2(60, 60)
	e.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(e)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	v.add_child(UI.lbl("%d • %s" % [id, st["state"]], 20, Color.WHITE if not locked else Color(1, 1, 1, 0.5), "display"))
	v.add_child(UI.lbl(loc["region"] + " • " + loc["title"], 11, Color(acc.r, acc.g, acc.b, 1.0).lightened(0.35) if not locked else Color(1, 1, 1, 0.35), "bold"))
	v.add_child(UI.lbl(st["food"], 11, Color(1, 1, 1, 0.55), "body"))
	var tag := App.t("story_locked") if locked else (App.t("story_done") if done else App.t("story_ready"))
	var tc := Color(0.5, 0.5, 0.5) if locked else (Color("34d399") if done else acc)
	h.add_child(UI.lbl(tag, 12, tc, "xbold"))
	if locked:
		b.pressed.connect(func(): App.sfx("lose", 0, [300.0, 0.0]))
	else:
		b.pressed.connect(func():
			App.sfx("tap")
			App.match_mode = "story"
			App.match_stage = i
			main.go("game"))
	return b
