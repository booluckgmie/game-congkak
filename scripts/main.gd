extends Control

var logic := CongkakLogic.new()
var buttons: Array[Button] = []
var stores: Array[Label] = []
var status := Label.new()

func _ready() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 12)
	add_child(root)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 22)
	root.add_child(status)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 10)
	root.add_child(row)
	stores.resize(2)
	stores[1] = _store_label()
	row.add_child(stores[1])

	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 10)
	row.add_child(mid)
	buttons.resize(CongkakLogic.SIZE)
	# Top row: Player 1 (indices 14..8, shown left->right). Bottom: Player 0 (0..6).
	var top := HBoxContainer.new()
	var bottom := HBoxContainer.new()
	for c in CongkakLogic.HOUSES:
		var ti := 14 - c
		top.add_child(_house_button(ti))
		bottom.add_child(_house_button(c))
	mid.add_child(top)
	mid.add_child(bottom)

	stores[0] = _store_label()
	row.add_child(stores[0])

	var restart := Button.new()
	restart.text = "New game"
	restart.pressed.connect(func(): logic.reset(); _refresh())
	root.add_child(restart)
	_refresh()

func _store_label() -> Label:
	var l := Label.new()
	l.custom_minimum_size = Vector2(90, 150)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 28)
	return l

func _house_button(i: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(90, 90)
	b.add_theme_font_size_override("font_size", 28)
	b.pressed.connect(func(): _on_house(i))
	buttons[i] = b
	return b

func _on_house(i: int) -> void:
	if logic.play(i):
		_refresh()

func _refresh() -> void:
	for i in CongkakLogic.SIZE:
		if buttons[i]:
			buttons[i].text = str(logic.board[i])
			buttons[i].disabled = logic.game_over or not (logic.is_own_house(logic.current, i) and logic.board[i] > 0)
	stores[0].text = "P1\n%d" % logic.board[7]
	stores[1].text = "P2\n%d" % logic.board[15]
	if logic.game_over:
		status.text = "Draw!" if logic.winner == 2 else "Player %d wins!" % (logic.winner + 1)
	else:
		status.text = "Player %d's turn" % (logic.current + 1)
