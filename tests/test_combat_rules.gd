extends GutTest
## Step 3: the swappable combat policies and the rules the pipeline
## delegates to — the enemy ship presets (rules 7.1), the mandatory/
## optional combat rule (rules 4 / 6.6 / 7.1, with the Pirate Captain
## carve-out), the firer's aimed damage (rules 6.3 / 6.6) and the
## Befriended Fallen's +1 projectile damage (rules 6.6).


var config: GameConfig
var catalog: ModuleCatalog
var factory: ShipFactory
var _ctx: CombatContext
var _events: Array[GameEvent]
var _state: GameState


func before_all() -> void:
	config = load("res://data/config/default_config.tres") as GameConfig
	catalog = ModuleCatalog.new()
	catalog.load_base()
	factory = ShipFactory.new(catalog, config)


func build(hull_id: StringName, module_ids: Array[StringName]) -> Ship:
	return factory.build(0, hull_id, module_ids, Vector2i(0, 0))


## Builds both sides, runs the pipeline with a ScriptedRng and feeds the
## events through the StateReducer (same harness as the pipeline tests).
func run_combat(rng_values: Array[int], attacker: Ship, defender: Ship) -> void:
	var side_a := CombatSide.new(0).with_ships([attacker])
	var side_b := CombatSide.new(-1).with_ships([defender])
	_ctx = CombatContext.new(side_a, side_b, GameRng.ScriptedRng.new(rng_values))
	_events = CombatPipeline.new().resolve(_ctx)
	_state = GameState.new()
	_state.ships[attacker.id] = attacker
	_state.ships[defender.id] = defender
	for ev in _events:
		StateReducer.apply(_state, ev)


func events_of(type: StringName) -> Array:
	var out: Array = []
	for ev in _events:
		if ev.type == type:
			out.append(ev)
	return out


func first_event_of(type: StringName) -> GameEvent:
	for ev in _events:
		if ev.type == type:
			return ev
	return null


# -- rules 7.1: the fixed enemy fleet compositions -------------------


func test_preset_pirate_fills_its_hull_exactly() -> void:
	var ship := ShipPresets.pirate(factory, Vector2i(3, 1))
	assert_not_null(ship, "the pirate preset builds (a push_error would fail this test)")
	assert_eq(ship.ship_kind, &"pirate")
	assert_eq(ship.owner_id, -1, "preset ships are not a player's")
	assert_eq(ship.square, Vector2i(3, 1))
	assert_eq(ship.hull.id, &"destroyer")
	var cost := 0
	for m in ship.modules:
		cost += m.data.hull_points
	assert_eq(cost, ship.hull.effective_space(config), "the loadout fills the hull exactly")
	var ids: Array[StringName] = []
	for m in ship.modules:
		ids.append(m.data.id)
	assert_eq(ids, [&"torpedo", &"shields_plus_6", &"warp_drive"], "rules 7.1 pirate loadout")


func test_preset_merchant_fills_its_hull_exactly() -> void:
	var ship := ShipPresets.merchant(factory, Vector2i(0, 4))
	assert_not_null(ship, "the merchant preset builds (a push_error would fail this test)")
	assert_eq(ship.ship_kind, &"merchant")
	assert_eq(ship.owner_id, -1)
	assert_eq(ship.hull.id, &"battleship")
	var cost := 0
	for m in ship.modules:
		cost += m.data.hull_points
	assert_eq(cost, ship.hull.effective_space(config), "the loadout fills the hull exactly")
	var ids: Array[StringName] = []
	for m in ship.modules:
		ids.append(m.data.id)
	assert_eq(ids, [&"laser", &"warp_drive", &"cargo", &"cargo", &"cargo"], "rules 7.1 merchant loadout")


# -- [OPEN] mandatory vs optional combat ------------------------------


func test_pirate_combat_is_mandatory() -> void:
	var player := build(&"battleship", [&"laser", &"warp_drive"])
	var pirates: Array[Ship] = [ShipPresets.pirate(factory, Vector2i(1, 1))]
	assert_true(MandatoryCombatRule.is_mandatory([player], pirates), "pirates attack you: mandatory")


func test_pirate_captain_makes_pirate_combat_optional() -> void:
	# Rules 6.6: "Pirates do not attack you, so combat against them is
	# not mandatory" while an operable Pirate Captain is aboard.
	var player := build(&"battleship", [&"pirate_captain", &"laser", &"warp_drive"])
	var pirates: Array[Ship] = [ShipPresets.pirate(factory, Vector2i(1, 1))]
	assert_false(MandatoryCombatRule.is_mandatory([player], pirates))


func test_damaged_pirate_captain_keeps_combat_mandatory() -> void:
	var player := build(&"battleship", [&"pirate_captain", &"laser", &"warp_drive"])
	player.modules[0].damage = player.modules[0].data.hull_points  # inoperable
	var pirates: Array[Ship] = [ShipPresets.pirate(factory, Vector2i(1, 1))]
	assert_true(MandatoryCombatRule.is_mandatory([player], pirates))


func test_merchant_combat_is_optional() -> void:
	var player := build(&"battleship", [&"laser", &"warp_drive"])
	var merchants: Array[Ship] = [ShipPresets.merchant(factory, Vector2i(2, 2))]
	assert_false(MandatoryCombatRule.is_mandatory([player], merchants))


func test_non_pirate_enemy_is_optional() -> void:
	var player := build(&"battleship", [&"laser", &"warp_drive"])
	var other := build(&"destroyer", [&"torpedo", &"warp_drive"])
	assert_false(MandatoryCombatRule.is_mandatory([player], [other]))


# -- rules 6.3 / 6.6: the firer aims the leaked damage -----------------


func test_chosen_assignment_applies_the_aim() -> void:
	# A 4-torpedo leak aimed entirely at the defender's Cargo: the Cargo
	# takes all 4 (and is destroyed), the Warp Drive nothing.
	var attacker := build(&"destroyer", [&"torpedo", &"warp_drive"])
	var defender := build(&"battleship", [&"cargo", &"warp_drive"])
	var side_a := CombatSide.new(0).with_ships([attacker])
	var side_b := CombatSide.new(-1).with_ships([defender])
	var ctx := CombatContext.new(side_a, side_b, GameRng.ScriptedRng.new([4]))
	ctx.chosen_assignments[1] = [
		{"ship_id": defender.id, "module_index": 0, "amount": 4},
	]
	var events: Array[GameEvent] = CombatPipeline.new().resolve(ctx)
	var state := GameState.new()
	state.ships[attacker.id] = attacker
	state.ships[defender.id] = defender
	for ev in events:
		StateReducer.apply(state, ev)
	var hit: GameEvent = first_event_for(ctx, &"module_damaged")
	assert_eq(hit.data["module_id"], "cargo", "the aim targets the Cargo")
	assert_eq(int(hit.data["damage_added"]), 4)
	assert_true(bool(hit.data["destroyed"]))
	assert_eq(defender.modules[0].damage, 4)
	assert_eq(defender.modules[1].damage, 0, "the aim keeps the drive clean")


func first_event_for(ctx: CombatContext, type: StringName) -> GameEvent:
	for ev in ctx.events:
		if ev.type == type:
			return ev
	return null


func test_chosen_assignment_mismatch_falls_back_to_spread() -> void:
	var attacker := build(&"destroyer", [&"torpedo", &"warp_drive"])
	var defender := build(&"battleship", [&"cargo", &"warp_drive"])
	var side_a := CombatSide.new(0).with_ships([attacker])
	var side_b := CombatSide.new(-1).with_ships([defender])
	var ctx := CombatContext.new(side_a, side_b, GameRng.ScriptedRng.new([1]))
	var rule := ChosenAssignmentRule.new([
		{"ship_id": defender.id, "module_index": 0, "amount": 2},  # covers 2 of 3
	])
	var hits: Array = rule.assign(ctx, 1, 3)
	assert_push_error("aim covers 2 of 3 leaked damage")
	assert_eq(hits.size(), 1)
	assert_eq(int(hits[0]["amount"]), 3, "the fallback spreads the full 3")
	assert_eq(int(hits[0]["module_index"]), 0, "spread puts it on the non-drive first")


func test_chosen_assignment_wrong_side_falls_back_to_spread() -> void:
	var attacker := build(&"destroyer", [&"torpedo", &"warp_drive"])
	var defender := build(&"battleship", [&"cargo", &"warp_drive"])
	var side_a := CombatSide.new(0).with_ships([attacker])
	var side_b := CombatSide.new(-1).with_ships([defender])
	var ctx := CombatContext.new(side_a, side_b, GameRng.ScriptedRng.new([1]))
	var rule := ChosenAssignmentRule.new([
		{"ship_id": attacker.id, "module_index": 0, "amount": 3},  # not on side 1
	])
	var hits: Array = rule.assign(ctx, 1, 3)
	assert_push_error("targets a module not on side 1")
	assert_eq(int(hits[0]["ship_id"]), defender.id, "the spread fallback hits the defender")


func test_chosen_assignment_ignores_zero_amount_entries() -> void:
	var attacker := build(&"destroyer", [&"torpedo", &"warp_drive"])
	var defender := build(&"battleship", [&"cargo", &"warp_drive"])
	var side_a := CombatSide.new(0).with_ships([attacker])
	var side_b := CombatSide.new(-1).with_ships([defender])
	var ctx := CombatContext.new(side_a, side_b, GameRng.ScriptedRng.new([1]))
	var rule := ChosenAssignmentRule.new([
		{"ship_id": defender.id, "module_index": 0, "amount": 3},
		{"ship_id": defender.id, "module_index": 1, "amount": 0},
	])
	var hits: Array = rule.assign(ctx, 1, 3)
	assert_eq(hits.size(), 1, "zero-amount entries are dropped, no error")


# -- rules 6.6: the Befriended Fallen ----------------------------------


func test_befriended_fallen_boosts_projectiles() -> void:
	# "Your projectile weapons deal 1 extra damage": torpedo roll 2 -> 3.
	var attacker := build(&"destroyer", [&"torpedo", &"befriended_fallen", &"warp_drive"])
	var defender := build(&"battleship", [&"warp_drive"])
	run_combat([2], attacker, defender)
	var hit: GameEvent = first_event_of(&"module_damaged")
	assert_eq(int(hit.data["damage_added"]), 3, "2 rolled + 1 Fallen = 3")
	assert_eq(defender.modules[0].damage, 3)


func test_befriended_fallen_ignores_lasers() -> void:
	# Lasers are beams, not projectiles: the +1 does not apply.
	var attacker := build(&"battleship", [&"laser", &"befriended_fallen", &"warp_drive"])
	var defender := build(&"battleship", [&"cargo", &"warp_drive"])
	run_combat([5], attacker, defender)
	var fired: GameEvent = first_event_of(&"weapon_fired")
	assert_eq(int(fired.data["damage"]), 5, "a laser is not boosted")
	assert_eq(defender.modules[0].damage, 4)
	assert_eq(defender.modules[1].damage, 1)


func test_befriended_fallen_only_helps_its_own_side() -> void:
	# The Fallen is aboard the DEFENDER: the attacker's torpedo is not
	# boosted (the modifier is queried on the firing side).
	var attacker := build(&"destroyer", [&"torpedo", &"warp_drive"])
	var defender := build(&"battleship", [&"befriended_fallen", &"cargo", &"warp_drive"])
	run_combat([2], attacker, defender)
	assert_eq(int(_ctx.weapon_damage[0]["amount"]), 2, "2 rolled, 2 dealt: the Fallen is not aboard the attacker")
	# Round-robin spread of the 2: 1 on the Fallen, 1 on the Cargo.
	assert_eq(defender.modules[0].damage, 1)
	assert_eq(defender.modules[1].damage, 1)


func test_fallen_applies_once_per_module_not_per_shot() -> void:
	# A re-firing torpedo (Befriended Aggressive) is one module firing:
	# [6, 6, 2] = 14, +1 once = 15 — not +1 per torpedo.
	var attacker := build(&"battleship", [&"torpedo", &"befriended_fallen", &"befriended_aggressive", &"warp_drive"])
	var defender := build(&"battleship", [&"warp_drive"])
	var side_a := CombatSide.new(0).with_ships([attacker])
	var side_b := CombatSide.new(-1).with_ships([defender])
	var ctx := CombatContext.new(side_a, side_b, GameRng.ScriptedRng.new([6, 6, 2]))
	var events: Array[GameEvent] = CombatPipeline.new().resolve(ctx)
	var fired: GameEvent = null
	for ev in events:
		if ev.type == &"torpedo_fired":
			fired = ev
	assert_eq(fired.data["rolls"], [6, 6, 2])
	assert_eq(int(_first_ledger_entry(ctx, &"torpedo")["amount"]), 15, "the +1 is per module")
	# The 15 leaks: the defender's Warp Drive soaks 4, the rest is lost.
	var state := GameState.new()
	state.ships[attacker.id] = attacker
	state.ships[defender.id] = defender
	for ev in events:
		StateReducer.apply(state, ev)
	assert_eq(defender.modules[0].damage, 4)


func _first_ledger_entry(ctx: CombatContext, behavior_id: StringName) -> Dictionary:
	for entry in ctx.weapon_damage:
		if entry["behavior_id"] == behavior_id:
			return entry
	return {}
