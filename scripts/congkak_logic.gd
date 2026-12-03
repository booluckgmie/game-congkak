class_name CongkakLogic
extends RefCounted
## Congkak rules. Board indices: 0..6 P0 houses, 7 P0 store (rumah),
## 8..14 P1 houses, 15 P1 store. Sowing runs in increasing index. Opposite of i is 14 - i.

const HOUSES := 7
const SIZE := 16
const STORE := [7, 15]
const MAX_ROUNDS := 7   # traditional matches are capped so they finish on mobile

static func initial_board() -> Array:
	var b := []
	for i in SIZE:
		b.append(0 if i in STORE else HOUSES)
	return b

static func is_own_house(p: int, i: int) -> bool:
	return i >= p * 8 and i < p * 8 + HOUSES

static func side_sum(b: Array, p: int) -> int:
	var s := 0
	for i in range(p * 8, p * 8 + HOUSES):
		s += b[i]
	return s

static func legal(b: Array, p: int) -> Array:
	var out := []
	for i in range(p * 8, p * 8 + HOUSES):
		if b[i] > 0:
			out.append(i)
	return out

## Pure move computation. Returns {board, steps, visited, outcome, capture, final_pit}.
## steps (when record): pick/drop/relay/capture/bonus events for animation.
static func compute(board: Array, p: int, start: int, record := true, burnt: Array = []) -> Dictionary:
	var b := board.duplicate()
	var own: int = STORE[p]
	var opp_store: int = STORE[1 - p]
	var steps := []
	var visited := [start]
	var pit := start
	var hand: int = b[pit]
	b[pit] = 0
	if record:
		steps.append({"t": "pick", "pit": pit, "hand": hand})
	var outcome := "end"
	var captured := 0
	var guard := 0
	var has_burnt := not burnt.is_empty()
	while hand > 0 and guard < 600:
		guard += 1
		pit = (pit + 1) % SIZE
		if pit == opp_store or (has_burnt and burnt[pit]):  # burnt houses (hangus) are skipped
			continue
		b[pit] += 1
		hand -= 1
		if not visited.has(pit):
			visited.append(pit)
		if record:
			steps.append({"t": "drop", "pit": pit, "left": hand})
		if hand == 0:
			if pit == own:
				outcome = "bonus"
				if record:
					steps.append({"t": "bonus"})
				break
			elif b[pit] > 1:
				hand = b[pit]
				b[pit] = 0
				if record:
					steps.append({"t": "relay", "pit": pit, "hand": hand})
			else:
				if is_own_house(p, pit):
					var opp := 14 - pit
					if b[opp] > 0:
						captured = b[opp] + 1
						b[own] += captured
						b[opp] = 0
						b[pit] = 0
						outcome = "capture"
						if record:
							steps.append({"t": "capture", "pit": pit, "opp": opp, "amount": captured})
				break
	return {"board": b, "steps": steps, "visited": visited, "outcome": outcome, "capture": captured, "final_pit": pit}

static func round_over(b: Array, current: int) -> bool:
	var s0 := side_sum(b, 0)
	var s1 := side_sum(b, 1)
	return (current == 0 and s0 == 0) or (current == 1 and s1 == 0) or (s0 == 0 and s1 == 0)

## Mutable game state wrapper.
var board: Array = initial_board()
var current := 0
var over := false
var winner := -1  # 0, 1 or 2 (draw) once over

# Traditional mode: multi-round match with burnt houses.
var traditional := false
var burnt: Array = []
var round_no := 1
var round_done := false   # round finished, match continues
var round_winner := -1

func reset() -> void:
	board = initial_board()
	current = 0
	over = false
	winner = -1
	burnt = []
	burnt.resize(SIZE)
	burnt.fill(false)
	round_no = 1
	round_done = false
	round_winner = -1

func can_play(pit: int) -> bool:
	return not over and is_own_house(current, pit) and board[pit] > 0

## Applies a precomputed result (from compute) for the current player.
func apply(res: Dictionary) -> void:
	board = res["board"]
	if round_over(board, current):
		finish_round()
		return
	if res["outcome"] != "bonus":
		current = 1 - current
		if round_over(board, current):
			finish_round()

func play(pit: int) -> bool:
	if not can_play(pit):
		return false
	apply(compute(board, current, pit, false, burnt))
	return true

func finish_round() -> void:
	for p in 2:
		board[STORE[p]] += side_sum(board, p)
		for i in range(p * 8, p * 8 + HOUSES):
			board[i] = 0
	var a: int = board[7]
	var c: int = board[15]
	round_winner = 0 if a > c else (1 if c > a else 2)
	if not traditional:
		over = true
		winner = round_winner
	elif a < HOUSES or c < HOUSES:
		# A player who cannot fill even one house loses the match.
		over = true
		winner = 1 if a < HOUSES else 0
	elif round_no >= MAX_ROUNDS:
		over = true
		winner = round_winner
	else:
		round_done = true

## Houses a player can refill from their rumah (7 seeds each, max 7 houses).
static func fillable(store_seeds: int) -> int:
	return mini(HOUSES, store_seeds / HOUSES)

## Traditional redistribution: each rumah refills whole houses from the left;
## the rest are burnt (hangus) for the coming round.
func start_next_round() -> void:
	if not round_done:
		return
	for p in 2:
		var n := fillable(board[STORE[p]])
		board[STORE[p]] -= n * HOUSES
		for h in HOUSES:
			board[p * 8 + h] = HOUSES if h < n else 0
			burnt[p * 8 + h] = h >= n
	round_no += 1
	round_done = false
	current = round_winner if round_winner < 2 else 0
