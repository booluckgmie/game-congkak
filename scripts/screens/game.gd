class_name GameScreen
extends Screen
## The match: themed board, HUD, AI turns, modals.

var logic := CongkakLogic.new()
var board: BoardView
var _slot: Control
var _status: Label
var _skip: Label
var _opp_name: Label
var _opp_sub: Label
var _opp_emblem: Emblem
var _me_name: Label
var _me_emblem: Emblem
var _speed_btn: Button
var _hand_btn: Button
var _food: Label
var _region: Label
var _preview_btn: Button
var _modal: Control
var _busy := false
var _gen := 0
var _speed := 1.0
var _preview_on := true
var _stage := 0
var _mode := "direct"
var _status_cb: Callable
var _audio: Array = [340.0, 16.0]
var _round_lbl: Label
var _op: CongkakOpening
var _choose_for := -1

signal _picked(pit: int)

func _ready() -> void:
	var root := VBoxContainer.new()
	UI.fill(root)
	root.offset_left = 14
	root.offset_right = -14
	root.offset_top = 12
	root.offset_bottom = -12
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	# header: opponent card + tools
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	root.add_child(head)
	var oc := UI.panel(Color(0.05, 0.03, 0.02, 0.78), Color(1, 1, 1, 0.18), 20, 1)
	oc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(oc)
	var oh := HBoxContainer.new()
	oh.add_theme_constant_override("separation", 10)
	oc.add_child(oh)
	_opp_emblem = Emblem.new()
	_opp_emblem.kind = -1
	_opp_emblem.custom_minimum_size = Vector2(42, 42)
	oh.add_child(_opp_emblem)
	var ov := VBoxContainer.new()
	ov.alignment = BoxContainer.ALIGNMENT_CENTER
	ov.add_theme_constant_override("separation", 0)
	oh.add_child(ov)
	_opp_name = UI.lbl("", 15, Color.WHITE, "xbold")
	_opp_sub = UI.lbl("", 11, Color("fde68a", 0.85), "bold")
	ov.add_child(_opp_name)
	ov.add_child(_opp_sub)
	var info := _tool("i", func(): _show_culture())
	head.add_child(info)
	_hand_btn = _tool("R", _flip)
	head.add_child(_hand_btn)
	_speed_btn = _tool("1x", _toggle_speed)
	head.add_child(_speed_btn)
	head.add_child(_tool("=", func(): _show_menu()))

	# culture strip
	var strip := UI.panel(Color(0.05, 0.03, 0.02, 0.65), Color(1, 1, 1, 0.15), 14, 1)
	root.add_child(strip)
	var sh := HBoxContainer.new()
	strip.add_child(sh)
	_food = UI.lbl("", 12, Color("fef3c7", 0.9), "bold")
	_food.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_food.clip_text = true
	sh.add_child(_food)
	_round_lbl = UI.lbl("", 10, Color("fde047"), "xbold")
	sh.add_child(_round_lbl)
	_region = UI.lbl("", 10, Color("fef3c7", 0.7), "xbold")
	sh.add_child(_region)

	# board
	_slot = Control.new()
	_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_slot.mouse_filter = Control.MOUSE_FILTER_PASS
	root.add_child(_slot)
	board = BoardView.new()
	_slot.add_child(board)
	_slot.resized.connect(_fit)
	board.pit_pressed.connect(_on_pit)
	board.pit_hovered.connect(_on_hover)
	board.sfx.connect(func(k: String, c: int): App.sfx(k, c, _audio))
	_slot.gui_input.connect(func(e: InputEvent):
		if _busy and e is InputEventMouseButton and e.pressed:
			board.skip = true)

	# status banner
	var sp := UI.panel(Color(0.05, 0.03, 0.02, 0.88), Color(1, 1, 1, 0.2), 18, 1)
	root.add_child(sp)
	var sb := HBoxContainer.new()
	sp.add_child(sb)
	_status = UI.lbl("", 14, Color("fef3c7"), "bold")
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.clip_text = true
	sb.add_child(_status)
	_skip = UI.tl("skip", 11, Color("fcd34d"), "bold")
	_skip.visible = false
	sb.add_child(_skip)

	# footer: me + toggles
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	root.add_child(foot)
	var mc := UI.panel(Color(0.05, 0.03, 0.02, 0.82), Color("34d399", 0.5), 20, 2)
	foot.add_child(mc)
	var mh := HBoxContainer.new()
	mh.add_theme_constant_override("separation", 10)
	mc.add_child(mh)
	_me_emblem = Emblem.new()
	_me_emblem.custom_minimum_size = Vector2(38, 38)
	mh.add_child(_me_emblem)
	_me_name = UI.lbl("", 15, Color.WHITE, "xbold")
	_me_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mh.add_child(_me_name)
	foot.add_child(UI.spacer(0, false))
	foot.get_child(foot.get_child_count() - 1).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview_btn = UI.btn("Jejak", Color(0.05, 0.03, 0.02, 0.8), Color(1, 1, 1, 0.2), 13)
	_preview_btn.custom_minimum_size = Vector2(76, 40)
	_preview_btn.pressed.connect(func():
		_preview_on = not _preview_on
		_style_preview())
	foot.add_child(_preview_btn)
	var snd := UI.btn("♪", Color(0.05, 0.03, 0.02, 0.8), Color(1, 1, 1, 0.2), 18)
	snd.custom_minimum_size = Vector2(44, 40)
	snd.pressed.connect(func():
		App.sound_on = not App.sound_on
		App.save()
		snd.modulate.a = 1.0 if App.sound_on else 0.4)
	foot.add_child(snd)
	_modal = Control.new()
	UI.fill(_modal)
	_modal.visible = false
	add_child(_modal)
	App.lang_changed.connect(func(): if visible: _refresh_static())

func _tool(text: String, cb: Callable) -> Button:
	var b := UI.btn(text, Color(0.05, 0.03, 0.02, 0.8), Color(1, 1, 1, 0.18), 16, UI.GOLD_LIGHT, 14)
	b.custom_minimum_size = Vector2(40, 44)
	b.pressed.connect(cb)
	return b

func _style_preview() -> void:
	_preview_btn.text = App.t("rules") if false else ("Jejak" if App.lang == "BM" else "Trail")
	UI.style_button(_preview_btn, Color(0.05, 0.03, 0.02, 0.8), Color("34d399") if _preview_on else Color(1, 1, 1, 0.2), 14,
		Color.WHITE if _preview_on else Color(1, 1, 1, 0.5), 13)

func _fit() -> void:
	var h := _slot.size.y
	var w := minf(_slot.size.x, h * 0.92)
	board.size = Vector2(w, h)
	board.position = Vector2((_slot.size.x - w) * 0.5, 0)

# ---------------------------------------------------------------- lifecycle
func enter() -> void:
	_gen += 1
	_mode = App.match_mode
	_stage = App.match_stage
	Music.play("stage%d" % _stage)
	var th := Stages.theme_of(_stage)
	main.fade_theme(th, 0.8)
	board.th = th
	board.landmark = _stage
	board.mirrored = false
	_audio = Stages.LIST[_stage]["audio"]
	_style_preview()
	_refresh_static()
	_reset_match()
	if _mode == "pvp":
		_begin()
	else:
		_show_versus()

func exit() -> void:
	_gen += 1
	_picked.emit(-1)
	_close_modal()

func _process(_d: float) -> void:
	if visible and board:
		board.th = main.bg.th

func _refresh_static() -> void:
	var st: Dictionary = Stages.LIST[_stage]
	var loc: Dictionary = st[App.lang]
	var pname := App.player_name if App.player_name != "" else App.t("default_player")
	_me_name.text = pname
	_me_emblem.kind = App.avatar
	_me_emblem.queue_redraw()
	board.label_bottom = App.t("rumah_you") if _mode != "pvp" else App.t("rumah_p1", [pname.to_upper()])
	board.label_top = App.t("rumah_opp") if _mode != "pvp" else App.t("rumah_p2")
	if _mode == "pvp":
		_opp_name.text = App.t("p2")
		_opp_sub.text = "2P"
		_opp_emblem.kind = 12
		_opp_emblem.tint = Color("f59e0b")
		_food.text = "Congkak Nusantara"
		_region.text = App.t("mode_pvp").to_upper()
	else:
		_opp_name.text = st["challenger"]
		_opp_sub.text = "%s • %s" % [st["state"], App.t("diff_" + App.difficulty)]
		_opp_emblem.kind = -1
		_opp_emblem.initial = st["initial"]
		_opp_emblem.tint = Stages.theme_of(_stage)["accent"]
		_food.text = st["food"]
		_region.text = loc["region"].to_upper()
	_opp_emblem.queue_redraw()
	_style_preview()
	_round_lbl.text = (App.t("round_n", [logic.round_no]) + "/%d  " % CongkakLogic.MAX_ROUNDS) if logic.traditional else ""
	if _status_cb.is_valid():
		_status.text = _status_cb.call()

func _reset_match() -> void:
	logic.reset()
	board.board = logic.board.duplicate()
	board.playable = []
	board.preview = []
	board.hand_pit = -1
	board.interactive = true
	board.burnt = logic.burnt
	board.hand2_pit = -1
	_choose_for = -1
	_busy = false

func _begin() -> void:
	Music.play("stage%d" % _stage)
	_close_modal()
	_reset_match()
	logic.traditional = App.rules == "traditional"
	board.burnt = logic.burnt
	_refresh_static()
	if logic.traditional:
		_run_opening()
	else:
		_next_turn()

# ---------------------------------------------------------------- traditional opening
func _choose(p: int) -> int:
	if _mode != "pvp" and p == 1:
		return CongkakAI.choose(_op.board, App.difficulty)
	var gen := _gen
	_choose_for = p
	board.playable = CongkakLogic.legal(_op.board, p)
	var pit: int = await _picked
	_choose_for = -1
	board.playable = []
	return pit if gen == _gen else -1

func _show_hands() -> void:
	board.hand_pit = _op.pit[0] if _op.state[0] == "sowing" else -1
	board.hand_count = _op.hand[0]
	board.hand2_pit = _op.pit[1] if _op.state[1] == "sowing" else -1
	board.hand2_count = _op.hand[1]

func _run_opening() -> void:
	var gen := _gen
	_busy = true
	_op = CongkakOpening.new(logic.board)
	_set_status(func(): return App.t("op_pick"))
	var a := await _choose(0)
	if gen != _gen or a < 0:
		return
	if _mode == "pvp":
		_set_status(func(): return App.t("op_pick_p2"))
	var b := await _choose(1)
	if gen != _gen or b < 0:
		return
	_op.start(0, a)
	_op.start(1, b)
	board.board = _op.board.duplicate()
	_set_status(func(): return App.t("op_run"))
	_skip.visible = true
	var combo := 0
	board.skip = false
	while not _op.done():
		var need := _op.choice_needed()
		if need >= 0:
			_show_hands()
			_set_status(func(): return App.t("op_choose") if need == 0 or _mode != "pvp" else App.t("op_choose_p2"))
			var pit := await _choose(need)
			if gen != _gen or pit < 0:
				return
			_op.start(need, pit)
			_set_status(func(): return App.t("op_run"))
			continue
		var ev := _op.step()
		board.board = _op.board.duplicate()
		_show_hands()
		for e in ev:
			match e["t"]:
				"drop":
					combo += 1
					App.sfx("drop", combo, _audio)
					board._pop[e["pit"]] = 1.0
				"relay": App.sfx("scoop", 0, _audio)
				"store": App.sfx("bonus", 0, _audio)
				"capture":
					App.sfx("capture", 0, _audio)
					for k in [e["pit"], e["opp"]]:
						board._flash[k] = 1.0
		if not board.skip:
			await get_tree().create_timer(0.17 / _speed).timeout
			if gen != _gen:
				return
	_skip.visible = false
	board.hand_pit = -1
	board.hand2_pit = -1
	logic.board = _op.board.duplicate()
	logic.current = _op.stop_order[0]
	board.board = logic.board.duplicate()
	_busy = false
	if CongkakLogic.round_over(logic.board, logic.current):
		logic.finish_round()
	else:
		var first := logic.current
		_set_status(func(): return App.t("op_first", [_who(1 - first), _who(first)]))
		await get_tree().create_timer(1.1).timeout
		if gen != _gen:
			return
	_next_turn()

func _who(p: int) -> String:
	if _mode == "pvp":
		return _pname() if p == 0 else App.t("p2")
	return _pname() if p == 0 else str(Stages.LIST[_stage]["challenger"])

func _flip() -> void:
	board.mirrored = not board.mirrored
	_hand_btn.text = "L" if board.mirrored else "R"
	App.sfx("tap")

func _toggle_speed() -> void:
	_speed = 2.0 if _speed == 1.0 else 1.0
	_speed_btn.text = "2x" if _speed == 2.0 else "1x"

func _set_status(cb: Callable) -> void:
	_status_cb = cb
	_status.text = cb.call()

func _pname() -> String:
	return App.player_name if App.player_name != "" else App.t("default_player")

# ---------------------------------------------------------------- turns
func _human_turn() -> bool:
	return _mode == "pvp" or logic.current == 0

func _next_turn() -> void:
	if logic.over:
		_finish()
		return
	if logic.round_done:
		_show_round_end()
		return
	board.board = logic.board.duplicate()
	if _human_turn():
		board.playable = CongkakLogic.legal(logic.board, logic.current)
		if _mode == "pvp":
			var who := logic.current
			_set_status(func(): return App.t("st_your", [_pname()]) if who == 0 else App.t("st_p2"))
		else:
			_set_status(func(): return App.t("st_your", [_pname()]))
	else:
		board.playable = []
		var cname: String = Stages.LIST[_stage]["challenger"]
		_set_status(func(): return App.t("st_think", [cname]))
		_ai_turn(_gen)

func _ai_turn(gen: int) -> void:
	await get_tree().create_timer(0.55).timeout
	if gen != _gen or logic.over:
		return
	var pit := CongkakAI.choose(logic.board, App.difficulty, logic.burnt)
	if pit >= 0:
		_run(pit)

func _on_pit(idx: int) -> void:
	if _choose_for >= 0:
		if CongkakLogic.is_own_house(_choose_for, idx) and _op.board[idx] > 0:
			_picked.emit(idx)
		return
	if _busy or logic.over or not _human_turn() or not logic.can_play(idx):
		return
	_run(idx)

func _on_hover(idx: int) -> void:
	if not _preview_on or _busy or idx < 0 or not (idx in board.playable):
		board.preview = []
		return
	board.preview = CongkakLogic.compute(logic.board, logic.current, idx, false, logic.burnt)["visited"]

func _run(pit: int) -> void:
	var gen := _gen
	_busy = true
	board.playable = []
	board.preview = []
	_skip.visible = true
	var res := CongkakLogic.compute(logic.board, logic.current, pit, true, logic.burnt)
	_set_status(func(): return App.t("st_sow"))
	var relays: Array = []
	for s in res["steps"]:
		if s["t"] == "relay":
			relays.append(s["hand"])
	await board.animate(res, _speed)
	if gen != _gen:
		return
	_skip.visible = false
	match res["outcome"]:
		"bonus": _set_status(func(): return App.t("st_bonus"))
		"capture":
			var amt: int = res["capture"]
			_set_status(func(): return App.t("st_capture", [amt]))
	logic.apply(res)
	if res["outcome"] != "end":
		await get_tree().create_timer(0.5).timeout
		if gen != _gen:
			return
	_busy = false  # stay locked through the bonus/capture pause so taps can't start a second move
	_next_turn()

# ---------------------------------------------------------------- modals
func _open_modal(content: Control) -> void:
	_close_modal()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	UI.fill(dim)
	_modal.add_child(dim)
	var cc := CenterContainer.new()
	UI.fill(cc)
	_modal.add_child(cc)
	cc.add_child(content)
	_modal.visible = true
	content.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(content, "modulate:a", 1.0, 0.2)

func _close_modal() -> void:
	_modal.visible = false
	for c in _modal.get_children():
		c.queue_free()

func _card(width := 440) -> Array:
	var th := Stages.theme_of(_stage)
	var p := UI.panel(Color(0.06, 0.04, 0.03, 0.97), th["border"], 28, 3)
	p.custom_minimum_size = Vector2(width, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	return [p, v]

func _show_versus() -> void:
	var st: Dictionary = Stages.LIST[_stage]
	var loc: Dictionary = st[App.lang]
	var th := Stages.theme_of(_stage)
	var cv := _card()
	var v: VBoxContainer = cv[1]
	var title := App.t("vs_title_story", [st["id"]]) if _mode == "story" else App.t("vs_title_random")
	v.add_child(UI.lbl(title.to_upper(), 12, th["accent"], "xbold", HORIZONTAL_ALIGNMENT_CENTER))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	var me := Emblem.new()
	me.kind = App.avatar
	me.custom_minimum_size = Vector2(76, 76)
	row.add_child(me)
	row.add_child(UI.lbl("VS", 28, Color.WHITE, "display"))
	var op := Emblem.new()
	op.kind = -1
	op.initial = st["initial"]
	op.tint = th["accent"]
	op.custom_minimum_size = Vector2(76, 76)
	row.add_child(op)
	var names := HBoxContainer.new()
	v.add_child(names)
	var l1 := UI.lbl(_pname(), 16, Color.WHITE, "xbold", HORIZONTAL_ALIGNMENT_CENTER)
	l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_child(l1)
	var l2 := UI.lbl(st["challenger"], 16, Color.WHITE, "xbold", HORIZONTAL_ALIGNMENT_CENTER)
	l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_child(l2)
	v.add_child(UI.lbl("%s • %s" % [st["state"], loc["region"]], 22, th["accent2"], "display", HORIZONTAL_ALIGNMENT_CENTER))
	var q := UI.lbl("\"%s\"" % loc["quote"], 14, Color(1, 1, 1, 0.85), "body", HORIZONTAL_ALIGNMENT_CENTER)
	q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(q)
	v.add_child(UI.lbl("%s: %s" % [App.t("vs_food"), st["food"]], 12, th["accent"], "bold", HORIZONTAL_ALIGNMENT_CENTER))
	var go := UI.tbtn("vs_start", th["accent"], th["accent2"], 20, Color("1c0a00"), 22)
	go.custom_minimum_size = Vector2(0, 56)
	go.pressed.connect(func(): App.sfx("bonus", 0, _audio); _begin())
	v.add_child(go)
	_open_modal(cv[0])

func _show_culture() -> void:
	if _mode == "pvp":
		return
	var st: Dictionary = Stages.LIST[_stage]
	var loc: Dictionary = st[App.lang]
	var th := Stages.theme_of(_stage)
	var cv := _card(420)
	var v: VBoxContainer = cv[1]
	v.add_child(UI.lbl(st["state"], 28, th["accent2"], "display", HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.lbl(loc["title"], 14, th["accent"], "xbold", HORIZONTAL_ALIGNMENT_CENTER))
	for t in [loc["landmark"], st["food"]]:
		var l := UI.lbl(t, 14, Color(1, 1, 1, 0.85), "body", HORIZONTAL_ALIGNMENT_CENTER)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	var c := UI.tbtn("close", th["accent"], th["accent2"], 16, Color("1c0a00"))
	c.custom_minimum_size = Vector2(0, 48)
	c.pressed.connect(_close_modal)
	v.add_child(c)
	_open_modal(cv[0])

func _show_menu(rules := false) -> void:
	var th := Stages.theme_of(_stage)
	var cv := _card(420)
	var v: VBoxContainer = cv[1]
	if rules:
		v.add_child(UI.tl("rules", 24, th["accent2"], "display", HORIZONTAL_ALIGNMENT_CENTER))
		for i in range(1, 5):
			var l := UI.tl("rule_%d" % i, 14, Color(1, 1, 1, 0.88))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(l)
		var b := UI.tbtn("close", th["accent"], th["accent2"], 16, Color("1c0a00"))
		b.custom_minimum_size = Vector2(0, 48)
		b.pressed.connect(func(): _show_menu())
		v.add_child(b)
	else:
		v.add_child(UI.tl("menu", 26, th["accent2"], "display", HORIZONTAL_ALIGNMENT_CENTER))
		v.add_child(UI.lang_toggle(13))
		(v.get_child(v.get_child_count() - 1) as Control).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var r := UI.tbtn("resume", th["accent"], th["accent2"], 18, Color("1c0a00"))
		r.custom_minimum_size = Vector2(0, 52)
		r.pressed.connect(_close_modal)
		v.add_child(r)
		var ru := UI.tbtn("rules", Color(0.1, 0.07, 0.05), th["border"], 16)
		ru.custom_minimum_size = Vector2(0, 48)
		ru.pressed.connect(func(): _show_menu(true))
		v.add_child(ru)
		var q := UI.tbtn("quit", Color(0.35, 0.08, 0.08), Color("f87171"), 16)
		q.custom_minimum_size = Vector2(0, 48)
		q.pressed.connect(func(): _close_modal(); main.go("hub"))
		v.add_child(q)
	_open_modal(cv[0])

func _show_round_end() -> void:
	board.board = logic.board.duplicate()
	board.playable = []
	App.sfx("bonus", 0, _audio)
	await get_tree().create_timer(0.7).timeout
	var th := Stages.theme_of(_stage)
	var me: int = logic.board[7]
	var opp: int = logic.board[15]
	var cv := _card(440)
	var v: VBoxContainer = cv[1]
	v.add_child(UI.lbl(App.t("rd_title", [logic.round_no]), 26, th["accent2"], "display", HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.lbl("%d  –  %d" % [me, opp], 44, Color.WHITE, "display", HORIZONTAL_ALIGNMENT_CENTER))
	for p in 2:
		var n := CongkakLogic.fillable(logic.board[CongkakLogic.STORE[p]])
		v.add_child(UI.lbl(App.t("rd_fill", [_who(p), n, CongkakLogic.HOUSES - n]), 14, Color(1, 1, 1, 0.85), "bold", HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.lbl(App.t("rd_note"), 12, Color(1, 1, 1, 0.6), "body", HORIZONTAL_ALIGNMENT_CENTER))
	_modal_btn(v, "rd_next", th, true, func():
		if not logic.round_done:
			return
		logic.start_next_round()
		board.burnt = logic.burnt
		board.board = logic.board.duplicate()
		_close_modal()
		_refresh_static()
		_next_turn())
	_open_modal(cv[0])

func _finish() -> void:
	var th := Stages.theme_of(_stage)
	var me: int = logic.board[7]
	var opp: int = logic.board[15]
	board.board = logic.board.duplicate()
	board.playable = []
	var st: Dictionary = Stages.LIST[_stage]
	var win := logic.winner == 0
	var draw := logic.winner == 2
	var title := ""
	var sub := ""
	if _mode == "pvp":
		title = App.t("go_draw") if draw else App.t("go_wins", [_pname() if win else App.t("p2")])
	elif draw:
		title = App.t("go_draw")
	elif win:
		title = App.t("go_win_state", [st["state"]]) if _mode == "story" else App.t("go_win")
	else:
		title = App.t("go_lose")
	if _mode == "story":
		if win:
			App.complete_stage(_stage)
			sub = App.t("go_all") if App.completed.size() >= 5 else (App.t("go_unlocked") if _stage < 4 else "")
		elif not draw:
			sub = App.t("go_lose_sub", [st["challenger"], st["state"]])
	elif _mode == "direct" and not draw:
		sub = "" if win else App.t("go_lose_sub", [st["challenger"], st["state"]])
	if logic.traditional and not draw:
		sub = (sub + "\n" if sub != "" else "") + App.t("go_cant_fill", [_who(1 - logic.winner)])
	App.sfx("win" if win else ("lose" if not draw and _mode != "pvp" else "bonus"), 0, _audio)
	if draw:
		Music.stop()
	else:
		Music.stinger("win" if win or _mode == "pvp" else "lose")
	await get_tree().create_timer(0.8).timeout
	var cv := _card(440)
	var v: VBoxContainer = cv[1]
	v.add_child(UI.lbl(title, 28, th["accent2"] if win or _mode == "pvp" else Color("fca5a5"), "display", HORIZONTAL_ALIGNMENT_CENTER))
	var score := UI.lbl("%d  –  %d" % [me, opp], 44, Color.WHITE, "display", HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(score)
	if sub != "":
		var sl := UI.lbl(sub, 14, Color(1, 1, 1, 0.8), "body", HORIZONTAL_ALIGNMENT_CENTER)
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(sl)
	if _mode == "story":
		if win and _stage < 4:
			_modal_btn(v, "go_next", th, true, func(): App.match_stage = _stage + 1; enter())
		elif not win:
			_modal_btn(v, "go_retry", th, true, func(): enter())
		_modal_btn(v, "go_map", th, false, func(): _close_modal(); main.go("story"))
	elif _mode == "direct":
		_modal_btn(v, "go_next_random", th, true, func(): App.match_stage = randi() % 5; enter())
	else:
		_modal_btn(v, "go_again", th, true, func(): _begin())
	_modal_btn(v, "go_lobby", th, false, func(): _close_modal(); main.go("hub"))
	_open_modal(cv[0])

func _modal_btn(v: VBoxContainer, key: String, th: Dictionary, primary: bool, cb: Callable) -> void:
	var b: Button
	if primary:
		b = UI.tbtn(key, th["accent"], th["accent2"], 18, Color("1c0a00"), 22)
	else:
		b = UI.tbtn(key, Color(0.1, 0.07, 0.05), th["border"], 16)
	b.custom_minimum_size = Vector2(0, 52)
	b.pressed.connect(cb)
	v.add_child(b)
