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
			var mover: Ship = state.ships[ev.data["ship_id"]]
			if ev.data.has("from"):
				mover.previous_square = ev.data["from"]
			mover.square = ev.data["to"]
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
		# -- map / hidden information (Step 4) --
		&"civ_chosen":
			state.players[ev.data["player_id"]].civ = StringName(ev.data["civ"])
		&"square_explored":
			var owner: PlayerState = state.players[ev.data["player_id"]]
			var square: String = ev.data["square"]
			var cards: Array = owner.map_layer.get(square, [])
			cards.append(SystemCard.from_dict(ev.data["card"]))
			owner.map_layer[square] = cards
		&"cross_layer_revealed":
			var pinger: PlayerState = state.players[ev.data["player_id"]]
			for entry in ev.data["entries"]:
				var other: int = int(entry["player_id"])
				var views: Dictionary = pinger.other_layer_views.get(other, {})
				views[String(entry["square"])] = SystemCard.from_dict(entry["card"])
				pinger.other_layer_views[other] = views
		&"ships_revealed":
			var pinger2: PlayerState = state.players[ev.data["player_id"]]
			for s in ev.data["ships"]:
				pinger2.known_ships[int(s["ship_id"])] = s["square"]
		&"location_broadcast":
			var square: Vector2i = ev.data["square"]
			var ship_id: int = int(ev.data["ship_id"])
			for pid in state.players:
				state.players[pid].known_ships[ship_id] = square
		# -- combat (Step 3): the pipeline emits, the reducer applies. --
		# Record-only events: the state they change is already reflected
		# by the state-changing events below; these exist for logs, UI
		# and replay narration.
		&"combat_started":
			pass
		&"torpedo_fired":
			pass
		&"intercept_roll":
			pass
		&"weapon_fired":
			pass
		# Removal from the map / rebuy is Phase 6; nothing to apply yet.
		&"ship_destroyed":
			pass
		&"combat_ended":
			pass
		&"shield_absorbed":
			var mods: Array = ev.data["modules"]
			for m in mods:
				var ship: Ship = state.ships[int(m["ship_id"])]
				ship.modules[int(m["module_index"])].damage += int(m["absorbed"])
		&"module_damaged":
			var ship: Ship = state.ships[ev.data["ship_id"]]
			var inst: ModuleInstance = ship.modules[int(ev.data["module_index"])]
			inst.damage += int(ev.data["damage_added"])
			if bool(ev.data["destroyed"]):
				# Rules 7.3: all the cargo / detachments are destroyed
				# with the module.
				inst.cargo = maxi(0, inst.cargo - int(ev.data["cargo_lost"]))
				inst.detachments = maxi(0, inst.detachments - int(ev.data["detachments_lost"]))
		&"cargo_spent":
			var ship: Ship = state.ships[ev.data["ship_id"]]
			var left := int(ev.data["amount"])
			for inst in ship.modules:
				if left <= 0:
					break
				var take := mini(left, inst.cargo)
				inst.cargo -= take
				left -= take
		_:
			push_error("StateReducer: unhandled event type '%s'." % String(ev.type))
