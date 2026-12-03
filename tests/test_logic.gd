extends SceneTree

func _init() -> void:
	var fails := 0
	var g := CongkakLogic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var total := func(b): return b.reduce(func(a, c): return a + c, 0)
	if total.call(g.board) != 98: fails += 1; print("FAIL initial seeds")
	# Known move: house 0 (7 seeds) lands in 1..7 -> store -> bonus turn.
	var r := CongkakLogic.compute(g.board, 0, 0)
	if r["outcome"] != "bonus" or r["board"][7] != 1: fails += 1; print("FAIL bonus move ", r["outcome"])
	for n in 300:
		g.reset()
		var moves := 0
		while not g.over and moves < 3000:
			var m := CongkakLogic.legal(g.board, g.current)
			if m.is_empty(): fails += 1; print("FAIL stuck"); break
			if not g.play(m[rng.randi() % m.size()]): fails += 1; print("FAIL rejected")
			moves += 1
			if total.call(g.board) != 98: fails += 1; print("FAIL seeds"); break
		if not g.over: fails += 1; print("FAIL no end ", n)
	# AI picks legal moves at every depth; animated steps match silent result.
	g.reset()
	for d in ["easy", "medium", "hard"]:
		var t0 := Time.get_ticks_msec()
		var mv := CongkakAI.choose(g.board, d)
		if mv < 8 or mv > 14: fails += 1; print("FAIL ai ", d, " ", mv)
		print("ai ", d, " -> ", mv, " (", Time.get_ticks_msec() - t0, " ms)")
	for i in 100:
		g.reset()
		var p := rng.randi() % 7
		var a := CongkakLogic.compute(g.board, 0, p, true)
		var bb := CongkakLogic.compute(g.board, 0, p, false)
		if a["board"] != bb["board"]: fails += 1; print("FAIL record mismatch")
	print("RESULT: ", "PASS" if fails == 0 else "FAILED (%d)" % fails)
	quit(fails)
