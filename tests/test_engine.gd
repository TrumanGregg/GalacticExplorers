extends GutTest
## Engine facade: the command -> spec -> resolve -> event -> reducer flow,
## plus the two invariants the whole architecture depends on:
##   1. replay determinism (seed + event log rebuilds the exact state)
##   2. engine independence (two engines in one process do not affect each
##      other, so simulations and hot-seat can coexist with the UI)


## Runs a full two-player setup game on a fresh engine and returns it.
## If `reverse` is true, player 1 commits before player 0.
func _run_setup_game(seed_value: int, reverse: bool = false) -> GameEngine:
	var eng := GameEngine.new(seed_value)
	eng.add_player(0, "Alice")
	eng.add_player(1, "Bob")
	eng.begin_setup()
	var order := [1, 0] if reverse else [0, 1]
	for pid in order:
		var res := eng.submit(SetupCommand.new(pid, &"terra", Vector2i(2, 2) if pid == 0 else Vector2i(1, 3)))
		assert_true(res.is_ok, "setup command from player %d accepted" % pid)
	return eng


## Flattens a GameState into a plain dictionary for comparisons.
func _snapshot(state: GameState) -> Dictionary:
	var out := {
		"round_number": state.round_number,
		"phase_id": String(state.phase_id),
		"is_over": state.is_over,
		"winner_id": state.winner_id,
		"players": {},
		"ships": {},
	}
	for pid in state.player_ids():
		var p: PlayerState = state.players[pid]
		out["players"][str(pid)] = {
			"civ": String(p.civ),
			"homeworld": JsonUtil.encode_value(p.homeworld_square),
			"wealth": p.wealth,
			"renown": p.renown,
			"is_set_up": p.is_set_up,
		}
	for sid in state.ships:
		out["ships"][str(sid)] = JsonUtil.encode_value(state.ships[sid].square)
	return out


func test_setup_flow_reaches_round_one() -> void:
	var eng := _run_setup_game(42)
	assert_eq(eng.state.round_number, 1, "setup_complete starts round 1")
	assert_eq(eng.state.phase_id, &"setup", "phase_id recorded")
	var alice: PlayerState = eng.state.players[0]
	var bob: PlayerState = eng.state.players[1]
	assert_eq(alice.civ, &"terra")
	assert_eq(alice.homeworld_square, Vector2i(2, 2))
	assert_true(alice.is_set_up)
	assert_eq(bob.homeworld_square, Vector2i(1, 3))
	assert_true(bob.is_set_up)
	# events[0] is the phase_changed from begin_setup(); resolution order is
	# sorted by player id, independent of submission order.
	var first := eng.event_log.events[1]
	assert_eq(first.type, &"civ_chosen", "civ choice is announced first")
	assert_eq(first.data["player_id"], 0, "events resolved in sorted player order")
	var setup_ev := eng.event_log.events[2]
	assert_eq(setup_ev.type, &"player_set_up")
	assert_eq(setup_ev.data["player_id"], 0)


func test_setup_events_are_private_until_reveal() -> void:
	var eng := _run_setup_game(42)
	# events[0] is the phase_changed.
	var civ_ev := eng.event_log.events[1]
	assert_eq(civ_ev.type, &"civ_chosen")
	assert_true(civ_ev.is_visible_to(0) and civ_ev.is_visible_to(1), "civ choice is public")
	var first := eng.event_log.events[2]
	assert_eq(first.type, &"player_set_up")
	assert_true(first.is_visible_to(0), "a player sees their own setup event")
	assert_false(first.is_visible_to(1), "the other player does not see it")
	var explored := eng.event_log.events[3]
	assert_eq(explored.type, &"square_explored")
	assert_true(explored.is_visible_to(0), "homeworld exploration is private")
	assert_false(explored.is_visible_to(1), "the other player does not see it")
	var last := eng.event_log.events[eng.event_log.events.size() - 1]
	assert_eq(last.type, &"setup_complete")
	assert_true(last.is_visible_to(0) and last.is_visible_to(1), "setup_complete is public")


func test_submit_order_does_not_change_outcome() -> void:
	var fwd := _run_setup_game(42)
	var rev := _run_setup_game(42, true)
	assert_eq(_snapshot(fwd.state), _snapshot(rev.state), "final state identical regardless of submission order")
	var a: Array[Dictionary] = []
	var b: Array[Dictionary] = []
	for ev in fwd.event_log.events:
		a.append(ev.to_dict())
	for ev in rev.event_log.events:
		b.append(ev.to_dict())
	assert_eq(a, b, "event streams identical regardless of submission order")


func test_replay_determinism_log_rebuilds_state() -> void:
	# The replay invariant: seed + log -> exact final state.
	var eng := _run_setup_game(1234)
	var log_path := "user://gut_engine_replay_%d.json" % Time.get_ticks_msec()
	assert_eq(eng.event_log.save_to_file(log_path), OK, "log saved")

	var loaded := EventLog.load_from_file(log_path)
	assert_not_null(loaded, "log loaded")
	assert_eq(loaded.seed_value, eng.event_log.seed_value, "seed survived the file")

	# Rebuild a state from nothing, applying the log through the reducer.
	var replayed := GameState.new()
	for pid in eng.state.player_ids():
		replayed.players[pid] = PlayerState.new(pid, eng.state.players[pid].name)
	for sid in eng.state.ships:
		var s: Ship = eng.state.ships[sid]
		replayed.ships[sid] = Ship.new(s.id, s.owner_id, Vector2i(-1, -1))
	for ev in loaded.events:
		StateReducer.apply(replayed, ev)

	assert_eq(_snapshot(replayed), _snapshot(eng.state), "replayed state matches live state exactly")


func test_two_engines_in_one_process_are_independent() -> void:
	var a := GameEngine.new(1)
	var b := GameEngine.new(2)
	a.add_player(0)
	a.add_player(1)
	a.begin_setup()
	b.add_player(0)
	b.add_player(1)
	b.begin_setup()

	var res_a := a.submit(SetupCommand.new(0, &"krypton", Vector2i(0, 2)))
	var res_b := b.submit(SetupCommand.new(0, &"terra", Vector2i(2, 4)))
	assert_true(res_a.is_ok)
	assert_true(res_b.is_ok)

	# Both players committed on A -> A resolves. B is still missing player 1
	# -> B must not resolve.
	a.submit(SetupCommand.new(1, &"necrontyr", Vector2i(3, 1)))

	var a1: PlayerState = a.state.players[0]
	var b1: PlayerState = b.state.players[0]
	assert_true(a1.is_set_up, "A's player 0 resolved")
	assert_false(b1.is_set_up, "B's player 0 is still waiting for player 1")

	b.submit(SetupCommand.new(1, &"draenor", Vector2i(2, 1)))

	assert_eq(a1.civ, &"krypton", "A kept its own civ choice")
	assert_eq(b1.civ, &"terra", "B kept its own civ choice")
	assert_eq(a.state.players[1].civ, &"necrontyr")
	assert_eq(b.state.players[1].civ, &"draenor")
	assert_eq(a.state.round_number, 1)
	assert_eq(b.state.round_number, 1)
	assert_eq(a.event_log.events.size(), b.event_log.events.size(), "log lengths match shape")
	# events[0] is the identical phase_changed; events[1] is the first
	# civ_chosen, whose civ differs between the two games.
	assert_ne(a.event_log.events[1].data, b.event_log.events[1].data, "but contents differ")


func test_events_are_deliverable_and_clear() -> void:
	var eng := _run_setup_game(7)
	assert_eq(eng.take_new_events().size(), eng.event_log.events.size(), "all events delivered once")
	assert_eq(eng.take_new_events().size(), 0, "second call returns nothing new")


func test_invalid_commands_are_rejected() -> void:
	var eng := GameEngine.new(99)
	eng.add_player(0)
	eng.begin_setup()

	var wrong_type := eng.submit(PassCommand.new(0))
	assert_false(wrong_type.is_ok, "setup rejects non-setup commands")

	var unknown := eng.submit(SetupCommand.new(7, &"terra", Vector2i(0, 0)))
	assert_false(unknown.is_ok, "unknown player rejected")

	var off_map := eng.submit(SetupCommand.new(0, &"terra", Vector2i(0, 0)))
	assert_false(off_map.is_ok, "square off the map rejected")

	var wrong_region := eng.submit(SetupCommand.new(0, &"krypton", Vector2i(2, 4)))
	assert_false(wrong_region.is_ok, "square outside the civ's starting region rejected")

	var res := eng.submit(SetupCommand.new(0, &"terra", Vector2i(2, 4)))
	assert_true(res.is_ok)
	var double := eng.submit(SetupCommand.new(0, &"krypton", Vector2i(1, 1)))
	assert_false(double.is_ok, "double setup rejected")
	assert_eq(eng.state.players[0].civ, &"terra", "first choice kept")


func test_commands_survive_the_registry() -> void:
	var orig := SetupCommand.new(3, &"krypton", Vector2i(2, 3))
	var rebuilt := CommandRegistry.build(orig.to_dict())
	assert_true(rebuilt is SetupCommand, "registry rebuilds the concrete type")
	assert_eq(rebuilt.player_id, 3)
	assert_eq(rebuilt.civ, &"krypton")
	assert_eq(rebuilt.homeworld_square, Vector2i(2, 3))
	var pass_rebuilt := CommandRegistry.build(PassCommand.new(5).to_dict())
	assert_true(pass_rebuilt is PassCommand)
	assert_eq(pass_rebuilt.player_id, 5)


func test_submit_after_game_over_is_rejected() -> void:
	var eng := _run_setup_game(55)
	StateReducer.apply(eng.state, GameEvent.new(&"game_won").with_data({"winner_id": 0}))
	var res := eng.submit(SetupCommand.new(1, &"terra", Vector2i(0, 0)))
	assert_false(res.is_ok, "no commands after the game is over")
