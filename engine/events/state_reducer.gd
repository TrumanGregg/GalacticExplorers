class_name StateReducer
extends RefCounted
## The ONLY place GameState is mutated. One branch per event type.
## Phases and combat resolve() by *returning events*; the engine feeds them
## through this reducer. This is what makes replays work: the same event
## list always produces the same state, on host and on every client.


static func apply(state: GameState, ev: GameEvent) -> void:
	match ev.type:
		&"player_set_up":
			var p: PlayerState = state.players[ev.data["player_id"]]
			p.civ = StringName(ev.data["civ"])
			p.homeworld_square = ev.data["square"]
			p.is_set_up = true
		&"ship_moved":
			state.ships[ev.data["ship_id"]].square = ev.data["to"]
		&"wealth_gained":
			state.players[ev.data["player_id"]].wealth += int(ev.data["amount"])
		&"renown_gained":
			state.players[ev.data["player_id"]].renown += int(ev.data["amount"])
		&"breakthrough_gained":
			state.players[ev.data["player_id"]].breakthrus += int(ev.data["amount"])
		&"phase_changed":
			state.phase_id = StringName(ev.data["phase"])
		&"setup_complete":
			state.round_number = 1
		&"game_won":
			state.is_over = true
			state.winner_id = int(ev.data["winner_id"])
		_:
			push_error("StateReducer: unhandled event type '%s'." % String(ev.type))
