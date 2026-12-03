extends SceneTree

func _init() -> void:
	var fails := 0
	var g := CongkakLogic.new()
	var total := func(): return g.board.reduce(func(a, b): return a + b, 0)
	if total.call() != 98: fails += 1; print("FAIL initial seeds")
	# Random playouts: seeds conserved, games terminate.
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for n in 300:
		g.reset()
		var moves := 0
		while not g.game_over and moves < 2000:
			var m := g.legal_moves()
			if m.is_empty(): break
			if not g.play(m[rng.randi() % m.size()]): fails += 1; print("FAIL legal move rejected")
			moves += 1
			if total.call() != 98: fails += 1; print("FAIL seed count"); break
		if not g.game_over: fails += 1; print("FAIL no termination in game ", n)
	if g.play(7): fails += 1; print("FAIL store play accepted")
	print("RESULT: ", "PASS" if fails == 0 else "FAILED (%d)" % fails)
	quit(fails)
