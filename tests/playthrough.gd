extends Node
## Dev tool: plays full matches through the real UI (both rule sets) and checks they finish.
## Usage: godot res://tests/playthrough.tscn -- <outdir>
var out := "/tmp/shots2"

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	App.player_name = "Adam"
	App.sound_on = false
	var main: Control = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.5).timeout
	var g: GameScreen = main.screens["game"]
	var fails := 0
	for rules in ["traditional", "quick"]:
		for mode in ["story", "direct"]:
			App.rules = rules
			App.match_mode = mode
			App.match_stage = 0 if mode == "story" else 3
			App.difficulty = "hard"
			main.go("game")
			await get_tree().create_timer(0.7).timeout
			if mode != "pvp":
				g._begin()
			g._speed = 12.0
			var n := 0
			var shot_open := false
			while not g.logic.over and n < 3000:
				await get_tree().process_frame
				if g._choose_for >= 0:
					if not shot_open and rules == "traditional" and mode == "story":
						shot_open = true
						await RenderingServer.frame_post_draw
						get_viewport().get_texture().get_image().save_png("%s/opening_pick.png" % out)
					var l := CongkakLogic.legal(g._op.board, g._choose_for)
					g._picked.emit(l[randi() % l.size()])
					continue
				if g.logic.round_done and g._modal.visible:
					if mode == "story" and not FileAccess.file_exists("%s/round_end.png" % out):
						await get_tree().create_timer(0.4).timeout
						await RenderingServer.frame_post_draw
						get_viewport().get_texture().get_image().save_png("%s/round_end.png" % out)
					for b in g._modal.find_children("*", "Button", true, false):
						if b.get_meta("tr", "") == "rd_next":
							b.pressed.emit()
					continue
				if not g._busy and g._human_turn() and not g.logic.over and not g.logic.round_done and g._choose_for < 0:
					var m := CongkakLogic.legal(g.logic.board, g.logic.current)
					if not m.is_empty():
						g._on_pit(m[randi() % m.size()])
						n += 1
			await get_tree().create_timer(1.6).timeout
			var ok: bool = g.logic.over and g.logic.board[7] + g.logic.board[15] == 98
			if not ok:
				fails += 1
			print(rules, "/", mode, " board=", g.logic.board, " burnt=", g.logic.burnt, ": over=", g.logic.over, " winner=", g.logic.winner, " score=", g.logic.board[7], "-", g.logic.board[15], " rounds=", g.logic.round_no, " moves=", n, " ", "OK" if ok else "FAIL")
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/over_%s_%s.png" % [out, rules, mode])
			g._close_modal()
	print("RESULT: ", "PASS" if fails == 0 else "FAILED")
	get_tree().quit()
