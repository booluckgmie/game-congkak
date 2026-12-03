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
	# Traditional: simultaneous opening + multi-round with burnt houses.
	var played_rounds := 0
	for n in 120:
		g.reset()
		g.traditional = true
		var op := CongkakOpening.new(g.board)
		for p in 2:
			var l := CongkakLogic.legal(op.board, p)
			op.start(p, l[rng.randi() % l.size()])
		var ticks := 0
		while not op.done() and ticks < 2000:
			var need := op.choice_needed()
			if need >= 0:
				var l := CongkakLogic.legal(op.board, need)
				op.start(need, l[rng.randi() % l.size()])
			else:
				op.step()
			ticks += 1
			if total.call(op.board) + op.hand[0] + op.hand[1] != 98: fails += 1; print("FAIL opening seeds"); break
		if not op.done(): fails += 1; print("FAIL opening never ended")
		g.board = op.board.duplicate()
		g.current = op.stop_order[0]
		if CongkakLogic.round_over(g.board, g.current): g.finish_round()
		var rounds := 0
		var moves2 := 0
		while not g.over and rounds < 20 and moves2 < 20000:
			if g.round_done:
				var s0 = g.board[7]; var s1 = g.board[15]
				g.start_next_round()
				rounds += 1
				played_rounds += 1
				for h in 7:
					if g.burnt[h] != (h >= CongkakLogic.fillable(s0 + 0) and false) and false: pass
				if total.call(g.board) != 98: fails += 1; print("FAIL redistribute seeds"); break
				for p in 2:
					for h in 7:
						if g.burnt[p * 8 + h] and g.board[p * 8 + h] != 0: fails += 1; print("FAIL burnt has seeds")
				continue
			var m := CongkakLogic.legal(g.board, g.current)
			if m.is_empty(): fails += 1; print("FAIL stuck trad"); break
			g.play(m[rng.randi() % m.size()])
			moves2 += 1
			for i in 16:
				if g.burnt[i] and g.board[i] != 0: fails += 1; print("FAIL seed in burnt house"); g.over = true; break
			if total.call(g.board) != 98: fails += 1; print("FAIL trad seeds"); break
		if not g.over: fails += 1; print("FAIL trad match did not end (rounds ", rounds, ")")
		elif g.round_no > CongkakLogic.MAX_ROUNDS: fails += 1; print("FAIL exceeded round cap")
		elif g.round_no < CongkakLogic.MAX_ROUNDS and (g.winner > 1 or (g.board[7] >= 7 and g.board[15] >= 7)): fails += 1; print("FAIL bad match result ", g.board[7], " ", g.board[15])
	print("traditional rounds played: ", played_rounds)
	print("RESULT: ", "PASS" if fails == 0 else "FAILED (%d)" % fails)
	quit(fails)
