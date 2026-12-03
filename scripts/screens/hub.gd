class_name HubScreen
extends Screen
## Main menu. The hero is a live Congkak board that plays itself, cycling
## through the five state themes so the menu already feels like the game.

var board: BoardView
var _slot: Control
var _gen := 0
var _diff_btns := {}
var _diff_desc: Label
var _rule_btns := {}
var _rule_desc: Label
var _demo := CongkakLogic.new()
var _stage := 0

func _ready() -> void:
	var root := VBoxContainer.new()
	UI.fill(root)
	root.offset_left = 20
	root.offset_right = -20
	root.offset_top = 16
	root.offset_bottom = -16
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	# --- top bar: profile chip, language, progress
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	root.add_child(top)
	var chip := UI.panel(Color(0.05, 0.03, 0.02, 0.72), Color("f59e0b", 0.4), 22, 1)
	chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(chip)
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 10)
	chip.add_child(ch)
	var av := Emblem.new()
	av.custom_minimum_size = Vector2(44, 44)
	ch.add_child(av)
	var nv := VBoxContainer.new()
	nv.alignment = BoxContainer.ALIGNMENT_CENTER
	nv.add_theme_constant_override("separation", 0)
	ch.add_child(nv)
	nv.add_child(UI.dyn(func(): return App.player_name if App.player_name != "" else App.t("default_player"), 16, Color("fef3c7"), "xbold"))
	nv.add_child(UI.dyn(func(): return "%s • %d/5 %s" % [App.rank_title(), App.completed.size(), App.t("regions")], 11, Color("fcd34d", 0.85), "bold"))
	set_meta("avatar_emblem", av)
	top.add_child(UI.lang_toggle())

	# --- title row
	var tr := HBoxContainer.new()
	tr.alignment = BoxContainer.ALIGNMENT_CENTER
	tr.add_theme_constant_override("separation", 14)
	root.add_child(tr)
	var star := Emblem.new()
	star.kind = 20
	star.float_anim = true
	star.custom_minimum_size = Vector2(76, 76)
	tr.add_child(star)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", -4)
	tr.add_child(tv)
	tv.add_child(UI.tl("tagline", 11, Color("fbbf24"), "xbold"))
	tv.add_child(UI.lbl("CONGKAK", 46, Color("fde68a"), "display"))
	tv.add_child(UI.lbl("NUSANTARA", 26, Color("f59e0b"), "display"))

	# --- hero board
	_slot = Control.new()
	_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slot.custom_minimum_size = Vector2(0, 200)
	root.add_child(_slot)
	board = BoardView.new()
	board.interactive = false
	board.show_labels = false
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slot.add_child(board)
	_slot.resized.connect(_fit_board)

	# --- difficulty
	var dp := UI.panel(Color(0.05, 0.03, 0.02, 0.75), Color("d97706", 0.35), 22, 1)
	root.add_child(dp)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 6)
	dp.add_child(dv)
	var dh := HBoxContainer.new()
	dv.add_child(dh)
	var dt := UI.tl("hub_diff", 11, Color("fcd34d"), "xbold")
	dt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dh.add_child(dt)
	_diff_desc = UI.lbl("", 12, Color("6ee7b7"), "bold")
	dh.add_child(_diff_desc)
	var dr := HBoxContainer.new()
	dr.add_theme_constant_override("separation", 8)
	dv.add_child(dr)
	for d in ["easy", "medium", "hard"]:
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 40)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): _set_diff(d))
		dr.add_child(b)
		_diff_btns[d] = b

	var rr := HBoxContainer.new()
	rr.add_theme_constant_override("separation", 8)
	dv.add_child(rr)
	var rt := UI.tl("hub_rules", 11, Color("fcd34d"), "xbold")
	rt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rr.add_child(rt)
	_rule_desc = UI.lbl("", 10, Color("fde68a", 0.6), "bold")
	_rule_desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rule_desc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_rule_desc.clip_text = true
	_rule_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rr.add_child(_rule_desc)
	for rk in ["traditional", "quick"]:
		var rb := Button.new()
		rb.custom_minimum_size = Vector2(98, 32)
		rb.pressed.connect(func(): App.rules = rk; App.save(); App.sfx("tap"); _refresh())
		rr.add_child(rb)
		_rule_btns[rk] = rb

	# --- modes
	var m1 := UI.card_button(10, "mode_direct", "mode_direct_s", Color("065f46", 0.9), Color("34d399", 0.7), Color("34d399"))
	m1.pressed.connect(func(): _play("direct"))
	root.add_child(m1)
	var m2 := UI.card_button(11, "mode_story", "mode_story_s", Color("92400e", 0.9), Color("fbbf24", 0.8), Color("fbbf24"))
	m2.pressed.connect(func(): App.sfx("tap"); main.go("story"))
	root.add_child(m2)
	var m3 := UI.card_button(12, "mode_pvp", "mode_pvp_s", Color(0.05, 0.03, 0.02, 0.8), Color("d97706", 0.5), Color("f59e0b"))
	m3.custom_minimum_size = Vector2(0, 62)
	m3.pressed.connect(func(): _play("pvp"))
	root.add_child(m3)

	App.lang_changed.connect(_refresh)

func _fit_board() -> void:
	var h := _slot.size.y
	var w := minf(_slot.size.x, h * 0.86)
	board.size = Vector2(w, h)
	board.position = Vector2((_slot.size.x - w) * 0.5, 0)

func _set_diff(d: String) -> void:
	App.difficulty = d
	App.save()
	App.sfx("tap")
	_refresh()

func _refresh() -> void:
	var cols := {"easy": Color("34d399"), "medium": Color("fbbf24"), "hard": Color("f87171")}
	for d in _diff_btns:
		var on: bool = d == App.difficulty
		var b: Button = _diff_btns[d]
		b.text = App.t("diff_" + d)
		UI.style_button(b, Color(cols[d].r, cols[d].g, cols[d].b, 0.28) if on else Color(0.05, 0.03, 0.02, 0.6),
			cols[d] if on else Color("92400e", 0.5), 16, Color.WHITE if on else Color("fde68a", 0.7), 15)
	for rk in _rule_btns:
		var on2: bool = rk == App.rules
		var rb2: Button = _rule_btns[rk]
		rb2.text = App.t("rules_" + rk)
		UI.style_button(rb2, Color("fbbf24", 0.25) if on2 else Color(0.05, 0.03, 0.02, 0.6),
			Color("fbbf24") if on2 else Color("92400e", 0.5), 14, Color.WHITE if on2 else Color("fde68a", 0.7), 13)
	_rule_desc.text = App.t("rules_%s_d" % App.rules)
	_diff_desc.text = "%s • %s" % [App.t("diff_" + App.difficulty), App.t("diff_%s_d" % App.difficulty)]
	_diff_desc.add_theme_color_override("font_color", cols[App.difficulty])
	(get_meta("avatar_emblem") as Emblem).kind = App.avatar
	(get_meta("avatar_emblem") as Emblem).queue_redraw()

func _play(mode: String) -> void:
	App.sfx("tap")
	App.match_mode = mode
	App.match_stage = randi() % Stages.LIST.size()
	main.go("game")

# ---------------------------------------------------------------- live demo
func enter() -> void:
	_refresh()
	_gen += 1
	_run_demo(_gen)

func exit() -> void:
	_gen += 1

func _run_demo(gen: int) -> void:
	await get_tree().process_frame
	_fit_board()
	while gen == _gen:
		_stage = (_stage + 1) % Stages.LIST.size()
		var th := Stages.theme_of(_stage)
		main.fade_theme(th, 1.6)
		board.th = th
		board.landmark = _stage
		_demo.reset()
		board.board = _demo.board.duplicate()
		board.hand_pit = -1
		await get_tree().create_timer(0.9).timeout
		var moves := 0
		while gen == _gen and not _demo.over and moves < 16:
			var pit := _pick_move()
			var res := CongkakLogic.compute(_demo.board, _demo.current, pit, true)
			await board.animate(res, 1.5)
			if gen != _gen:
				return
			_demo.apply(res)
			board.board = _demo.board.duplicate()
			moves += 1
			await get_tree().create_timer(0.35).timeout
		await get_tree().create_timer(0.8).timeout

func _pick_move() -> int:
	var moves := CongkakLogic.legal(_demo.board, _demo.current)
	var best: int = moves[0]
	var best_score := -1.0
	for m in moves:
		var r := CongkakLogic.compute(_demo.board, _demo.current, m, false)
		var store: int = CongkakLogic.STORE[_demo.current]
		var sc: float = (r["board"][store] - _demo.board[store]) + (3.0 if r["outcome"] == "bonus" else 0.0) + randf() * 2.5
		if sc > best_score:
			best_score = sc
			best = m
	return best

func _process(_d: float) -> void:
	if visible and board:
		board.th = main.bg.th
