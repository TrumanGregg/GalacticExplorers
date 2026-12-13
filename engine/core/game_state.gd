class_name GameState
extends RefCounted
## The one authoritative state of a game: players, ships, round and phase.
##
## It is plain data only; the rules that change it live in phases, combat
## and the StateReducer. Per-player map layers and ship knowledge live on
## each PlayerState (Step 4); the hidden per-player view is built by the
## Projection.


var round_number: int = 0
var phase_id: StringName = &""
## int -> PlayerState
var players: Dictionary = {}
## int -> Ship
var ships: Dictionary = {}
var is_over: bool = false
var winner_id: int = -1


## All player ids in sorted order (stable iteration rule).
func player_ids() -> Array[int]:
	var ids: Array[int] = []
	for id in players:
		ids.append(int(id))
	ids.sort()
	return ids


## Players who must act this phase, in sorted order.
func active_player_ids() -> Array[int]:
	var ids: Array[int] = []
	for id in player_ids():
		if players[id].is_alive:
			ids.append(id)
	return ids
