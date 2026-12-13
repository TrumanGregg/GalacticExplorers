extends GutTest
## StateReducer: the only place state changes, so every branch gets a test.


func _make_state() -> GameState:
	var state := GameState.new()
	state.players[0] = PlayerState.new(0, "Alice")
	state.players[1] = PlayerState.new(1, "Bob")
	state.ships[9] = Ship.new(9, 0, Vector2i(0, 0))
	return state


func test_player_set_up() -> void:
	var state := _make_state()
	StateReducer.apply(state, GameEvent.new(&"player_set_up").with_data({
		"player_id": 0,
		"civ": &"terra",
		"square": Vector2i(2, 2),
	}))
	assert_eq(state.players[0].civ, &"terra")
	assert_eq(state.players[0].homeworld_square, Vector2i(2, 2))
	assert_true(state.players[0].is_set_up)


func test_wealth_renown_breakthrough() -> void:
	var state := _make_state()
	StateReducer.apply(state, GameEvent.new(&"wealth_gained").with_data({"player_id": 1, "amount": 5}))
	StateReducer.apply(state, GameEvent.new(&"renown_gained").with_data({"player_id": 1, "amount": 2}))
	StateReducer.apply(state, GameEvent.new(&"breakthrough_gained").with_data({"player_id": 1, "amount": 1}))
	assert_eq(state.players[1].wealth, 5)
	assert_eq(state.players[1].renown, 2)
	assert_eq(state.players[1].breakthrus, 1)


func test_ship_moved() -> void:
	var state := _make_state()
	StateReducer.apply(state, GameEvent.new(&"ship_moved").with_data({
		"ship_id": 9,
		"to": Vector2i(3, 2),
	}))
	assert_eq(state.ships[9].square, Vector2i(3, 2))


func test_phase_changed_and_setup_complete() -> void:
	var state := _make_state()
	StateReducer.apply(state, GameEvent.new(&"phase_changed").with_data({"phase": &"setup"}))
	assert_eq(state.phase_id, &"setup")
	StateReducer.apply(state, GameEvent.new(&"setup_complete").with_data({"player_count": 2}))
	assert_eq(state.round_number, 1)


func test_game_won() -> void:
	var state := _make_state()
	StateReducer.apply(state, GameEvent.new(&"game_won").with_data({"winner_id": 1}))
	assert_true(state.is_over)
	assert_eq(state.winner_id, 1)


func test_unhandled_event_reports_an_error() -> void:
	var state := _make_state()
	# Unknown events must not crash and must not change state, but they do
	# report a push_error (asserted here so GUT does not count it as unexpected).
	StateReducer.apply(state, GameEvent.new(&"unknown_event_for_testing"))
	assert_push_error("unhandled event type", "unhandled event type is reported")
	assert_false(state.is_over)
	assert_eq(state.round_number, 0)
