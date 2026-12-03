extends Node
## Dev tool: plays full matches through the real UI, checks they finish. Usage: godot res://tests/playthrough.tscn -- <outdir>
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
	for mode in ["story", "direct", "pvp"]:
		App.match_mode = mode
		App.match_stage = 0 if mode == "story" else 3
		App.difficulty = "hard"
		main.go("game")
		await get_tree().create_timer(0.7).timeout
		g._begin()
		g._speed = 12.0
		var n := 0
		while not g.logic.over and n < 600:
			await get_tree().process_frame
			if not g._busy and g._human_turn() and not g.logic.over:
				var m := CongkakLogic.legal(g.logic.board, g.logic.current)
				g._on_pit(m[randi() % m.size()])
				n += 1
		await get_tree().create_timer(1.6).timeout
		print(mode, ": over=", g.logic.over, " winner=", g.logic.winner, " score=", g.logic.board[7], "-", g.logic.board[15], " moves=", n, " completed=", App.completed)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/over_%s.png" % [out, mode])
		g._close_modal()
	get_tree().quit()
