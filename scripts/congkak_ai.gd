class_name CongkakAI
extends RefCounted
## AI plays as player index 1. Depths mirror the prototype: easy 1, medium 2, hard 4.

const DEPTH := {"easy": 1, "medium": 2, "hard": 4}

static func evaluate(b: Array) -> float:
	return (b[15] - b[7]) * 2.4 + (CongkakLogic.side_sum(b, 1) - CongkakLogic.side_sum(b, 0)) * 0.45

static func minimax(b: Array, depth: int, maximizing: bool, alpha: float, beta: float, ext: int = 2, burnt: Array = []) -> float:
	if depth == 0 or CongkakLogic.side_sum(b, 0) == 0 or CongkakLogic.side_sum(b, 1) == 0:
		return evaluate(b)
	var player := 1 if maximizing else 0
	var pits := CongkakLogic.legal(b, player)
	if pits.is_empty():
		return evaluate(b)
	var best := -99999.0 if maximizing else 99999.0
	for pit in pits:
		var sim := CongkakLogic.compute(b, player, pit, false, burnt)
		var bonus: bool = sim["outcome"] == "bonus"
		var next_max: bool = maximizing if bonus else not maximizing
		# Bonus turns extend the search, but only a couple of times (else chains explode).
		var keep := bonus and ext > 0
		var ev := minimax(sim["board"], depth if keep else depth - 1, next_max, alpha, beta, ext - 1 if keep else ext, burnt)
		if maximizing:
			best = maxf(best, ev)
			alpha = maxf(alpha, ev)
		else:
			best = minf(best, ev)
			beta = minf(beta, ev)
		if beta <= alpha:
			break
	return best

static func choose(b: Array, difficulty: String, burnt: Array = []) -> int:
	var pits := CongkakLogic.legal(b, 1)
	if pits.is_empty():
		return -1
	var chosen: int = pits[0]
	if difficulty == "easy":
		if randf() < 0.7:
			return pits[randi() % pits.size()]
		var best := -9999
		for pit in pits:
			var gain: int = CongkakLogic.compute(b, 1, pit, false, burnt)["board"][15] - b[15]
			if gain > best:
				best = gain
				chosen = pit
		return chosen
	var depth: int = DEPTH.get(difficulty, 2)
	var best_val := -99999.0
	for pit in pits:
		var sim := CongkakLogic.compute(b, 1, pit, false, burnt)
		var bonus: bool = sim["outcome"] == "bonus"
		var val := minimax(sim["board"], depth - 1, bonus, -99999.0, 99999.0, 2, burnt)
		if bonus:
			val += 2.2
		if sim["outcome"] == "capture":
			val += sim["capture"] * 0.9
		val += randf() * 0.15
		if val > best_val:
			best_val = val
			chosen = pit
	return chosen
