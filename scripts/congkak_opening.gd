class_name CongkakOpening
extends RefCounted
## Traditional simultaneous opening. Both players choose a house and sow at the
## same time (one drop each per tick). Landing rules per sower:
##  - own rumah: choose another of your houses and continue ("choose" state)
##  - filled house: pick it up and keep sowing
##  - empty own house: capture the opposite seeds if any, then stop ("mati")
##  - empty opponent house: stop
## The player who stopped first plays the first normal turn.

var board: Array
var pit := [-1, -1]
var hand := [0, 0]
var state := ["idle", "idle"]   # idle | sowing | choose | stopped
var stop_order: Array = []

func _init(b: Array) -> void:
	board = b.duplicate()

## Pick up a house and start (or resume) sowing for player p.
func start(p: int, house: int) -> void:
	pit[p] = house
	hand[p] = board[house]
	board[house] = 0
	state[p] = "sowing"

func choice_needed() -> int:
	for p in 2:
		if state[p] == "choose":
			return p
	return -1

func done() -> bool:
	return state[0] == "stopped" and state[1] == "stopped"

func _next(i: int, p: int) -> int:
	var n := (i + 1) % CongkakLogic.SIZE
	if n == CongkakLogic.STORE[1 - p]:
		n = (n + 1) % CongkakLogic.SIZE
	return n

func _stop(p: int) -> void:
	state[p] = "stopped"
	hand[p] = 0
	stop_order.append(p)

## One tick: every sowing player drops one seed. Returns events for animation/sfx.
func step() -> Array:
	var ev := []
	for p in 2:
		if state[p] != "sowing":
			continue
		var pos := _next(pit[p], p)
		pit[p] = pos
		board[pos] += 1
		hand[p] -= 1
		ev.append({"t": "drop", "p": p, "pit": pos})
		if hand[p] > 0:
			continue
		if pos == CongkakLogic.STORE[p]:
			ev.append({"t": "store", "p": p})
			if CongkakLogic.legal(board, p).is_empty():
				_stop(p)
			else:
				state[p] = "choose"
		elif board[pos] > 1:
			hand[p] = board[pos]
			board[pos] = 0
			ev.append({"t": "relay", "p": p, "pit": pos})
		else:
			if CongkakLogic.is_own_house(p, pos):
				var opp := 14 - pos
				if board[opp] > 0:
					var amt: int = board[opp] + 1
					board[CongkakLogic.STORE[p]] += amt
					board[opp] = 0
					board[pos] = 0
					ev.append({"t": "capture", "p": p, "pit": pos, "opp": opp, "amount": amt})
			_stop(p)
	return ev
