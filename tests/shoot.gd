extends Node
## Dev tool: runs the real game scene and saves screenshots. Usage: godot res://tests/shoot.tscn -- <outdir>
var out := "/tmp/shots"

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	App.player_name = "Aisyah"
	App.avatar = 1
	var main: Control = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _shot("1_splash", 2.2)
	await _shot("2_hub_a", 3.0)
	await _shot("3_hub_b", 6.0)
	main.go("story")
	await _shot("4_story", 1.0)
	App.match_mode = "story"; App.match_stage = 1
	main.go("game")
	await _shot("5_versus", 1.0)
	var g: GameScreen = main.screens["game"]
	g._begin()
	await _shot("6_game", 0.8)
	g._on_pit(3)
	await _shot("7_sowing", 0.9)
	await _shot("8_after", 3.0)
	get_tree().quit()

func _shot(name: String, wait: float) -> void:
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("saved ", name)
