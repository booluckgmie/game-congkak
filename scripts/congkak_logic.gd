class_name CongkakLogic
extends RefCounted
## Simplified Congkak rules (2 players, 7 houses each, 2 stores).
## Board indices (counter-clockwise sowing = increasing index, wrapping):
##   0..6   Player 0 houses     7  Player 0 store
##   8..14  Player 1 houses     15 Player 1 store
## Opposite of house i (0..6) is 14 - i.

const HOUSES := 7
const SIZE := 16
const STORE := [7, 15]

var board: Array[int] = []
var current := 0
var game_over := false
var winner := -1  # 0, 1, or 2 for draw (valid once game_over)

func _init() -> void:
	reset()

func reset() -> void:
	board.clear()
	for i in SIZE:
		board.append(0 if i in STORE else HOUSES)
	current = 0
	game_over = false
	winner = -1

func house_range(p: int) -> Array:
	var start := p * 8
	return range(start, start + HOUSES)

func is_own_house(p: int, i: int) -> bool:
	return i >= p * 8 and i < p * 8 + HOUSES

func legal_moves(p: int = current) -> Array[int]:
	var out: Array[int] = []
	for i in house_range(p):
		if board[i] > 0:
			out.append(i)
	return out

func _next(i: int, p: int) -> int:
	var n := (i + 1) % SIZE
	if n == STORE[1 - p]:  # skip opponent's store
		n = (n + 1) % SIZE
	return n

## Plays a move for the current player. Returns false if illegal.
func play(house: int) -> bool:
	if game_over or not is_own_house(current, house) or board[house] == 0:
		return false
	var p := current
	var pos := house
	var hand := board[pos]
	board[pos] = 0
	var extra_turn := false
	var guard := 0
	while hand > 0 and guard < 10000:
		guard += 1
		pos = _next(pos, p)
		board[pos] += 1
		hand -= 1
		if hand > 0:
			continue
		# Last seed dropped at pos.
		if pos == STORE[p]:
			extra_turn = true
		elif board[pos] > 1:
			hand = board[pos]  # relay: pick up and keep sowing
			board[pos] = 0
		elif is_own_house(p, pos):
			var opp := 14 - pos
			if board[opp] > 0:  # capture
				board[STORE[p]] += board[opp] + 1
				board[opp] = 0
				board[pos] = 0
		# else: empty opponent house -> turn ends
	_check_end()
	if not game_over and not extra_turn:
		current = 1 - current
		if legal_moves(current).is_empty():
			current = 1 - current  # pass if no moves
	return true

func _check_end() -> void:
	if legal_moves(0).is_empty() or legal_moves(1).is_empty():
		for p in 2:
			for i in house_range(p):
				board[STORE[p]] += board[i]
				board[i] = 0
		game_over = true
		var a: int = board[STORE[0]]
		var b: int = board[STORE[1]]
		winner = 0 if a > b else (1 if b > a else 2)
