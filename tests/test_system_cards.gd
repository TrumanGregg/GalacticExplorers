extends GutTest
## Step 4a (rules §8): SystemCard JSON round-trips, the per-kind behavior
## registry, and the engine-owned deck (draw, weighted rolls, reshuffle).


func _state_with(player_count: int) -> GameState:
	var state := GameState.new()
	for i in player_count:
		state.players[i] = PlayerState.new(i)
	return state


func test_deck_composition() -> void:
	var entries := SystemCardData.deck_entries()
	assert_eq(entries.size(), 16, "16 cards by default")
	var counts: Dictionary = {}
	for kind in entries:
		counts[kind] = int(counts.get(kind, 0)) + 1
	for kind in SystemCardData.DECK_COUNTS:
		assert_eq(int(counts.get(kind, 0)), int(SystemCardData.DECK_COUNTS[kind]), "count of %s" % String(kind))


func test_card_dict_round_trip() -> void:
	var card := SystemCard.new(&"alien_civilization")
	card.data["alive"] = true
	var rebuilt := SystemCard.from_dict(card.to_dict())
	assert_eq(rebuilt.kind, &"alien_civilization")
	assert_eq(rebuilt.data["alive"], true)


func test_behavior_registry_maps_kinds_to_behaviors() -> void:
	var expectations := {
		&"homeworld": "HomeworldBehavior",
		&"alien_civilization": "AlienCivilizationBehavior",
		&"habitable_world": "HabitableWorldBehavior",
		&"mining_operation": "MiningOperationBehavior",
		&"black_hole": "BlackHoleBehavior",
		&"ancient_gateway": "AncientGatewayBehavior",
		&"supernova": "SupernovaBehavior",
		&"nebula": "NebulaBehavior",
		&"asteroid_belt": "AsteroidBeltBehavior",
		&"colossal_space_battle": "ColossalSpaceBattleBehavior",
	}
	for kind in expectations:
		var behavior := SystemCardBehavior.for_card(SystemCard.new(kind))
		var behavior_script: GDScript = behavior.get_script()
		assert_eq(behavior_script.get_global_name(), String(expectations[kind]), "behavior for %s" % String(kind))
	var unknown := SystemCardBehavior.for_card(SystemCard.new(&"void"))
	assert_push_error("no behavior for kind", "unknown kind is reported")
	var unknown_script: GDScript = unknown.get_script()
	assert_eq(unknown_script.get_global_name(), "SystemCardBehavior", "falls back to the base behavior")


func test_behavior_hooks() -> void:
	assert_eq(SystemCardBehavior.for_card(SystemCard.new(&"black_hole")).extra_move_with_ace_pilot(), 1)
	assert_true(SystemCardBehavior.for_card(SystemCard.new(&"ancient_gateway")).allows_gate_drive())
	assert_true(SystemCardBehavior.for_card(SystemCard.new(&"nebula")).may_stay_hidden_from_scan())

	var dead := SystemCard.new(&"alien_civilization")
	dead.data["alive"] = false
	assert_true(SystemCardBehavior.for_card(dead).deeper_exploration_costs_movement())
	var alive := SystemCard.new(&"alien_civilization")
	alive.data["alive"] = true
	assert_false(SystemCardBehavior.for_card(alive).deeper_exploration_costs_movement())

	var nova := SystemCardBehavior.for_card(SystemCard.new(&"supernova"))
	assert_eq(nova.evacuation_wealth_per_item(), 2)
	assert_eq(nova.shields_to_survive_detonation(), 3)

	var belt := SystemCardBehavior.for_card(SystemCard.new(&"asteroid_belt"))
	assert_eq(belt.battle_damage_adjustment(true), 1, "the player who knew gets the bonus")
	assert_eq(belt.battle_damage_adjustment(false), -1, "opponents take the penalty")

	var colossal := SystemCardBehavior.for_card(SystemCard.new(&"colossal_space_battle"))
	assert_eq(colossal.pirates_per_side(), 1)
	assert_eq(colossal.merchants_per_side(), 1)

	# The base behavior answers neutral defaults for everything.
	var base := SystemCardBehavior.for_card(SystemCard.new(&"habitable_world"))
	assert_eq(base.extra_move_with_ace_pilot(), 0)
	assert_false(base.allows_gate_drive())
	assert_false(base.may_stay_hidden_from_scan())
	assert_false(base.deeper_exploration_costs_movement())
	assert_eq(base.battle_damage_adjustment(true), 0)


func test_factory_draws_the_whole_deck_without_replacement() -> void:
	var factory := SystemCardFactory.new(GameRng.new(7), SystemCardData.deck_entries())
	var drawn: Dictionary = {}
	for i in 16:
		var card: SystemCard = factory.draw(_state_with(2), 0)
		drawn[card.kind] = int(drawn.get(card.kind, 0)) + 1
		assert_true(SystemCardData.DECK_COUNTS.has(card.kind), "drawn kind comes from the deck")
	assert_eq(factory.deck_size(), 0, "deck exhausted after 16 draws")
	for kind in SystemCardData.DECK_COUNTS:
		assert_eq(int(drawn.get(kind, 0)), int(SystemCardData.DECK_COUNTS[kind]), "every %s drawn" % String(kind))


func test_factory_reshuffles_when_empty() -> void:
	var factory := SystemCardFactory.new(GameRng.new(11), SystemCardData.deck_entries())
	for i in 20:
		var card: SystemCard = factory.draw(_state_with(2), 0)
		assert_true(SystemCardData.DECK_COUNTS.has(card.kind), "card %d still valid after reshuffle" % i)
	assert_eq(factory.deck_size(), 12, "20 draws consume one full deck plus 4")


func test_alien_alive_or_dead_is_rolled_when_drawn() -> void:
	var alive_factory := SystemCardFactory.new(GameRng.ScriptedRng.new([1]), [&"alien_civilization"])
	var alive_card: SystemCard = alive_factory.draw(_state_with(2), 0)
	assert_true(bool(alive_card.data["alive"]), "roll 1 of 2 -> alive")
	var dead_factory := SystemCardFactory.new(GameRng.ScriptedRng.new([2]), [&"alien_civilization"])
	var dead_card: SystemCard = dead_factory.draw(_state_with(2), 0)
	assert_false(bool(dead_card.data["alive"]), "roll 2 of 2 -> dead")


func test_colossal_picks_two_distinct_other_players() -> void:
	var factory := SystemCardFactory.new(GameRng.ScriptedRng.new([1, 2]), [&"colossal_space_battle"])
	var card: SystemCard = factory.draw(_state_with(3), 0)
	assert_eq(int(card.data["side_a"]), 1, "first roll picks the first other player")
	assert_eq(int(card.data["side_b"]), 2, "rerolled on a tie -> the second other player")


func test_colossal_with_one_opponent_uses_it_for_both_sides() -> void:
	var factory := SystemCardFactory.new(GameRng.ScriptedRng.new([1]), [&"colossal_space_battle"])
	var card: SystemCard = factory.draw(_state_with(2), 0)
	assert_eq(int(card.data["side_a"]), 1)
	assert_eq(int(card.data["side_b"]), 1, "the lone opponent fields both fleets")


func test_colossal_with_no_other_players_has_no_fleets() -> void:
	var factory := SystemCardFactory.new(GameRng.ScriptedRng.new([]), [&"colossal_space_battle"])
	var card: SystemCard = factory.draw(_state_with(1), 0)
	assert_eq(int(card.data["side_a"]), -1)
	assert_eq(int(card.data["side_b"]), -1)
