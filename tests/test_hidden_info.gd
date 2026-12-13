extends GutTest
## Step 4a hidden information (rules §2): setup explores the homeworld on
## the player's own layer, the reveal events feed per-player knowledge, and
## the Projection is what each player actually sees.


func _run_setup() -> GameEngine:
	var eng := GameEngine.new(42)
	eng.add_player(0, "Alice")
	eng.add_player(1, "Bob")
	eng.begin_setup()
	assert_true(eng.submit(SetupCommand.new(0, &"terra", Vector2i(2, 2))).is_ok)
	assert_true(eng.submit(SetupCommand.new(1, &"krypton", Vector2i(1, 3))).is_ok)
	return eng


func test_setup_explores_the_homeworld_on_the_players_own_layer() -> void:
	var eng := _run_setup()
	var alice: PlayerState = eng.state.players[0]
	var bob: PlayerState = eng.state.players[1]
	var alice_cards: Array = alice.map_layer.get("C3", [])
	assert_eq(alice_cards.size(), 1)
	var alice_card: SystemCard = alice_cards[0]
	assert_eq(alice_card.kind, &"homeworld")
	assert_eq(alice_card.data["civ"], "terra")
	var bob_cards: Array = bob.map_layer.get("B4", [])
	assert_eq(bob_cards.size(), 1)
	assert_eq((bob_cards[0] as SystemCard).kind, &"homeworld")
	# The homeworld is not a deck draw: the shared deck is untouched.
	assert_eq(eng.card_factory.deck_size(), 16)


func test_projection_hides_other_players_layer_and_homeworld() -> void:
	var eng := _run_setup()
	var view: GameState = PlayerProjection.state_for(eng.state, 0)
	var alice_view: PlayerState = view.players[0]
	var bob_view: PlayerState = view.players[1]
	assert_eq(alice_view.homeworld_square, Vector2i(2, 2), "own homeworld is visible")
	assert_eq(alice_view.map_layer.size(), 1, "own layer is visible")
	assert_eq(bob_view.map_layer.size(), 0, "the other player's layer is hidden")
	assert_eq(bob_view.homeworld_square, Vector2i(-1, -1), "the other homeworld is hidden until seen")
	assert_eq(bob_view.civ, &"krypton", "civ choice is public")
	# The projection is a fresh snapshot: mutating it does not touch the state.
	bob_view.wealth = 999
	assert_eq(eng.state.players[1].wealth, 0)


func test_cross_layer_reveal_shows_the_other_homeworld() -> void:
	var eng := _run_setup()
	var alice_card: SystemCard = eng.state.players[0].map_layer["C3"][0]
	StateReducer.apply(eng.state, GameEvent.new(&"cross_layer_revealed").with_data({
		"player_id": 1,
		"entries": [
			{"player_id": 0, "square": "C3", "card": alice_card.to_dict()},
		],
	}).with_audience([1]))
	var bob_view: GameState = PlayerProjection.state_for(eng.state, 1)
	assert_eq(bob_view.players[0].homeworld_square, Vector2i(2, 2), "a seen homeworld becomes visible")
	# The reveal is private to the pinger: Alice's world is unchanged.
	var alice_view: GameState = PlayerProjection.state_for(eng.state, 0)
	assert_eq(alice_view.players[1].homeworld_square, Vector2i(-1, -1))
	var reveal: Dictionary = eng.state.players[1].other_layer_views[0]
	assert_eq((reveal["C3"] as SystemCard).kind, &"homeworld", "the card is stored on the pinger's view")


func test_ship_knowledge_and_broadcasts() -> void:
	var eng := _run_setup()
	eng.add_ship(Ship.new(10, 0, Vector2i(2, 2)))
	eng.add_ship(Ship.new(11, 1, Vector2i(1, 3)))
	# Bob discovers Alice's ship with a ping: private knowledge.
	StateReducer.apply(eng.state, GameEvent.new(&"ships_revealed").with_data({
		"player_id": 1,
		"ships": [
			{"ship_id": 10, "square": Vector2i(2, 2)},
		],
	}).with_audience([1]))
	var bob_view: GameState = PlayerProjection.state_for(eng.state, 1)
	assert_eq(bob_view.ships[10].square, Vector2i(2, 2), "a pinged ship's position is known")
	assert_eq(bob_view.ships[11].square, Vector2i(1, 3), "own ship is always visible")
	var alice_view: GameState = PlayerProjection.state_for(eng.state, 0)
	assert_eq(alice_view.ships[11].square, Vector2i(-1, -1), "Alice has not seen Bob's ship")

	# A broadcast updates every player's knowledge of that ship.
	StateReducer.apply(eng.state, GameEvent.new(&"location_broadcast").with_data({
		"player_id": 1,
		"ship_id": 11,
		"square": Vector2i(2, 3),
	}))
	assert_eq(eng.state.players[0].known_ships[11], Vector2i(2, 3))
	assert_eq(eng.state.players[1].known_ships[11], Vector2i(2, 3))
	var alice_view2: GameState = PlayerProjection.state_for(eng.state, 0)
	assert_eq(alice_view2.ships[11].square, Vector2i(2, 3), "the broadcast reaches Alice's view")


func test_events_for_filters_by_audience() -> void:
	var eng := _run_setup()
	var all: Array[GameEvent] = eng.event_log.events
	assert_eq(all.size(), 8, "phase_changed + 3 per player + setup_complete")
	var for_bob := PlayerProjection.events_for(1, all)
	# Public: phase_changed, civ x2, setup_complete. Private: his own 2.
	assert_eq(for_bob.size(), 6, "Bob sees the public events plus his own private ones")
	for ev in for_bob:
		assert_true(ev.is_visible_to(1), "delivered event is visible to Bob")
	for ev in all:
		if not ev.is_visible_to(1):
			assert_false(for_bob.has(ev), "hidden event is not delivered")


func test_secrets_survive_the_log_round_trip() -> void:
	var eng := _run_setup()
	var alice_card: SystemCard = eng.state.players[0].map_layer["C3"][0]
	var reveal := GameEvent.new(&"cross_layer_revealed").with_data({
		"player_id": 1,
		"entries": [
			{"player_id": 0, "square": "C3", "card": alice_card.to_dict()},
		],
	}).with_audience([1])
	StateReducer.apply(eng.state, reveal)
	eng.event_log.append(reveal)  # the engine's _emit does both

	var path := "user://gut_hidden_info_replay_%d.json" % Time.get_ticks_msec()
	assert_eq(eng.event_log.save_to_file(path), OK, "log saved")
	var loaded := EventLog.load_from_file(path)
	assert_not_null(loaded, "log loaded")

	var replayed := GameState.new()
	replayed.players[0] = PlayerState.new(0, "Alice")
	replayed.players[1] = PlayerState.new(1, "Bob")
	for ev in loaded.events:
		StateReducer.apply(replayed, ev)

	var alice: PlayerState = replayed.players[0]
	var alice_cards: Array = alice.map_layer.get("C3", [])
	assert_eq(alice_cards.size(), 1, "layer survived the round trip")
	assert_eq((alice_cards[0] as SystemCard).kind, &"homeworld")
	assert_eq((alice_cards[0] as SystemCard).data["civ"], "terra", "card data survived")
	var bob_view: GameState = PlayerProjection.state_for(replayed, 1)
	assert_eq(bob_view.players[0].homeworld_square, Vector2i(2, 2), "the reveal survived the round trip")
