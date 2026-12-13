extends GutTest
## Step 3: the combat pipeline, end to end. Torpedoes fire first
## (7.2.1), lasers and the fighter roll 5/6 to intercept (7.2.2) and that
## roll is their damage roll (7.2.3), shields absorb (lasers halved,
## railguns doubled), and leaks spread non-drive-first (7.2.4/7.3).
##
## The pipeline is a ledger: it never mutates a Ship; the StateReducer
## applies the events. Every die comes from a ScriptedRng, so all numbers
## below are exact.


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


## Builds both sides, runs the pipeline with a ScriptedRng and feeds the
## events through the StateReducer on a fresh GameState holding the same
## Ship objects — what the host engine does (Phase 5).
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


func build(hull_id: StringName, module_ids: Array[StringName]) -> Ship:
	return factory.build(0, hull_id, module_ids, Vector2i(0, 0))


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


func test_events_frame_the_combat() -> void:
	var attacker := build(&"destroyer", [&"torpedo", &"warp_drive"])
	var defender := build(&"battleship", [&"warp_drive"])
	run_combat([3], attacker, defender)
	var started: GameEvent = _events[0]
	assert_eq(started.type, &"combat_started", "first event is combat_started")
	assert_eq(started.data["side_0"], [attacker.id])
	assert_eq(started.data["side_1"], [defender.id])
	var ended: GameEvent = _events[_events.size() - 1]
	assert_eq(ended.type, &"combat_ended", "last event is combat_ended")
	var sides: Array = ended.data["sides"]
	assert_eq(int(sides[1]["ships"][0]["damage_taken"]), 3, "the log keeps the damage totals")


func test_pipeline_is_a_ledger_the_reducer_applies() -> void:
	var attacker := build(&"destroyer", [&"torpedo", &"warp_drive"])
	var defender := build(&"battleship", [&"warp_drive"])
	var side_a := CombatSide.new(0).with_ships([attacker])
	var side_b := CombatSide.new(-1).with_ships([defender])
	var ctx := CombatContext.new(side_a, side_b, GameRng.ScriptedRng.new([3]))
	var events: Array[GameEvent] = CombatPipeline.new().resolve(ctx)
	assert_eq(defender.modules[0].damage, 0, "resolve() must not mutate Ships")
	assert_eq(attacker.modules[0].damage, 0, "resolve() must not mutate Ships")
	var state := GameState.new()
	state.ships[attacker.id] = attacker
	state.ships[defender.id] = defender
	for ev in events:
		StateReducer.apply(state, ev)
	assert_eq(defender.modules[0].damage, 3, "the reducer applies the leaked damage")


func test_torpedo_damage_reaches_the_hull_when_there_is_no_shield() -> void:
	var attacker := build(&"destroyer", [&"torpedo", &"warp_drive"])
	var defender := build(&"battleship", [&"warp_drive"])
	run_combat([3], attacker, defender)
	var fired: GameEvent = first_event_of(&"torpedo_fired")
	assert_not_null(fired, "the torpedo fires in step 1")
	assert_eq(fired.data["rolls"], [3])
	assert_true(events_of(&"intercept_roll").is_empty(), "no laser or fighter: no intercept rolls")
	var shield: GameEvent = null
	var leaked := 0
	for ev in events_of(&"shield_absorbed"):
		if int(ev.data["side"]) == 1:
			shield = ev
			leaked = int(ev.data["leaked"])
	assert_not_null(shield)
	assert_eq(leaked, 3, "with no shields everything leaks to the hull")
	var hit: GameEvent = first_event_of(&"module_damaged")
	assert_eq(hit.data["damage_added"], 3, "the Warp Drive takes the 3")
	assert_false(bool(hit.data["destroyed"]), "3 < 4: the drive survives")


func test_intercept_on_5_and_6_cancels_the_torpedo() -> void:
	for roll in [5, 6]:
		var a := build(&"destroyer", [&"torpedo", &"warp_drive"])
		var d := build(&"battleship", [&"laser", &"warp_drive"])
		run_combat([2, roll], a, d)
		var rec: GameEvent = first_event_of(&"intercept_roll")
		assert_not_null(rec)
		assert_eq(int(rec.data["roll"]), roll)
		assert_true(bool(rec.data["hit"]), "a %d intercepts" % roll)
		assert_eq(int(rec.data["torpedo_ship_id"]), a.id)
		assert_eq(rec.data["torpedo_rolls"], [2])
		# The torpedo's 2 is cancelled: the defender takes nothing from it.
		assert_eq(d.modules[0].damage, 0, "the cancelled torpedo hit nothing")
		assert_eq(d.modules[1].damage, 0)
		# But the laser still fires (7.2.3): its intercept roll IS its
		# damage roll, and the %d lands on the attacker's Torpedo (4),
		# the rest on the Warp Drive.
		assert_eq(a.modules[0].damage, 4, "the laser's %d destroys the Torpedo" % roll)
		assert_eq(a.modules[1].damage, roll - 4, "the rest leaks to the Warp")


func test_no_intercept_on_4() -> void:
	var attacker := build(&"destroyer", [&"torpedo", &"warp_drive"])
	var defender := build(&"battleship", [&"laser", &"warp_drive"])
	run_combat([2, 4], attacker, defender)
	var rec: GameEvent = first_event_of(&"intercept_roll")
	assert_eq(int(rec.data["roll"]), 4)
	assert_false(bool(rec.data["hit"]), "a 4 does not intercept")
	var shield: GameEvent = null
	for ev in events_of(&"shield_absorbed"):
		if int(ev.data["side"]) == 1:
			shield = ev
	assert_eq(int(shield.data["leaked"]), 2, "the torpedo reaches the hull")


func test_laser_reuses_its_intercept_roll_for_damage() -> void:
	# The doc: "Lasers use their intercept roll as their damage roll."
	var attacker := build(&"destroyer", [&"torpedo", &"warp_drive"])
	var defender := build(&"battleship", [&"laser", &"warp_drive"])
	run_combat([2, 5], attacker, defender)
	var fired: GameEvent = first_event_of(&"weapon_fired")
	assert_not_null(fired)
	assert_eq(fired.data["module_id"], "laser")
	assert_eq(fired.data["rolls"], [5], "the damage roll IS the intercept roll")
	assert_true(bool(fired.data["reuses_intercept_roll"]))
	assert_eq(int(fired.data["damage"]), 5)
	# The laser's 5 lands on the attacker: Torpedo (4) destroyed, Warp 1.
	var laser_hit: GameEvent = first_event_of(&"module_damaged")
	assert_eq(laser_hit.data["module_id"], "torpedo")
	assert_eq(int(laser_hit.data["damage_added"]), 4)
	assert_true(bool(laser_hit.data["destroyed"]))
	assert_eq(_state.ships[attacker.id].modules[1].damage, 1)


func test_shield_halves_laser_damage() -> void:
	var attacker := build(&"battleship", [&"laser", &"warp_drive"])
	var defender := build(&"destroyer", [&"shields_plus_6", &"warp_drive"])
	run_combat([4], attacker, defender)
	var shield: GameEvent = null
	for ev in events_of(&"shield_absorbed"):
		if int(ev.data["side"]) == 1:
			shield = ev
	assert_eq(int(shield.data["absorbed"]), 2, "4 laser damage is halved to 2 vs shields")
	assert_eq(int(shield.data["leaked"]), 0)
	var mods: Array = shield.data["modules"]
	assert_eq(int(mods[0]["absorbed"]), 2, "absorption damages the shield module")
	assert_true(bool(mods[0]["destroyed"]), "2 absorbed >= 2 Hull Points: shield out for future combats")
	assert_eq(_state.ships[defender.id].modules[0].damage, 2, "the reducer records the shield damage")
	assert_true(events_of(&"module_damaged").is_empty(), "nothing leaked: no hull assignment")


func test_shield_doubles_railgun_damage() -> void:
	var attacker := build(&"battleship", [&"railgun", &"warp_drive"])
	var defender := build(&"battleship", [&"shields_plus_26", &"warp_drive"])
	run_combat([4], attacker, defender)
	var shield: GameEvent = null
	for ev in events_of(&"shield_absorbed"):
		if int(ev.data["side"]) == 1:
			shield = ev
	assert_eq(int(shield.data["absorbed"]), 8, "4 railgun damage doubles to 8 vs shields")
	var mods: Array = shield.data["modules"]
	assert_true(bool(mods[0]["destroyed"]), "8 absorbed >= 8 Hull Points")


func test_torpedo_is_not_converted_vs_shields() -> void:
	var attacker := build(&"destroyer", [&"torpedo", &"warp_drive"])
	var defender := build(&"destroyer", [&"shields_plus_6", &"warp_drive"])
	run_combat([4], attacker, defender)
	var shield: GameEvent = null
	for ev in events_of(&"shield_absorbed"):
		if int(ev.data["side"]) == 1:
			shield = ev
	assert_eq(int(shield.data["absorbed"]), 4, "torpedoes are neither halved nor doubled")
	assert_eq(int(shield.data["leaked"]), 0)


func test_destroyed_cargo_loses_its_cargo() -> void:
	var attacker := build(&"destroyer", [&"torpedo", &"warp_drive"])
	var defender := build(&"battleship", [&"cargo", &"warp_drive"])
	_state = null
	# Set up the cargo before running: the defender's Cargo module holds 1.
	# (run_combat rebuilds _state, so load it afterwards.)
	var cargo_module: ModuleInstance = defender.modules[0]
	cargo_module.cargo = 1
	run_combat([4], attacker, defender)
	var hit: GameEvent = first_event_of(&"module_damaged")
	assert_eq(hit.data["module_id"], "cargo")
	assert_eq(int(hit.data["damage_added"]), 4, "4 >= 4 Hull Points: destroyed")
	assert_true(bool(hit.data["destroyed"]))
	assert_eq(int(hit.data["cargo_lost"]), 1, "the rules 7.3 cargo consequence")
	assert_eq(cargo_module.cargo, 0, "the reducer destroys the cargo")


func test_swarm_spends_all_cargo_3d6_x3() -> void:
	var attacker := build(&"battleship", [&"nano_swarm", &"cargo", &"cargo", &"warp_drive"])
	var defender := build(&"battleship", [&"warp_drive"])
	attacker.modules[1].cargo = 1
	attacker.modules[2].cargo = 1
	run_combat([2, 5, 1], attacker, defender)
	var fired: GameEvent = first_event_of(&"weapon_fired")
	assert_eq(fired.data["rolls"], [2, 5, 1], "2 Cargo = 3d6")
	assert_eq(int(fired.data["damage"]), 24, "(2+5+1) x 3 = 24")
	var spent: GameEvent = first_event_of(&"cargo_spent")
	assert_not_null(spent, "the Cargo is consumed")
	assert_eq(int(spent.data["amount"]), 2)
	assert_eq(attacker.modules[1].cargo, 0, "the reducer spends the Cargo in list order")
	assert_eq(attacker.modules[2].cargo, 0)
	# 24 leaks: the Warp Drive (4) soaks what it can, the rest is lost.
	assert_eq(defender.modules[0].damage, 4)


func test_swarm_partial_and_zero_cargo() -> void:
	var attacker := build(&"battleship", [&"nano_swarm", &"cargo", &"cargo", &"warp_drive"])
	var defender := build(&"battleship", [&"warp_drive"])
	attacker.modules[1].cargo = 1
	attacker.modules[2].cargo = 1
	var side_a := CombatSide.new(0).with_ships([attacker])
	var side_b := CombatSide.new(-1).with_ships([defender])
	var ctx := CombatContext.new(side_a, side_b, GameRng.ScriptedRng.new([2, 5]))
	ctx.swarm_cargo_spent[attacker.id] = 1
	var events: Array[GameEvent] = CombatPipeline.new().resolve(ctx)
	var fired: GameEvent = null
	for ev in events:
		if ev.type == &"weapon_fired":
			fired = ev
	assert_eq(fired.data["rolls"], [2, 5], "1 Cargo = 2d6")
	assert_eq(int(fired.data["damage"]), 14, "(2+5) x 2 = 14")

	var bare := build(&"battleship", [&"nano_swarm", &"warp_drive"])
	var bare_defender := build(&"battleship", [&"warp_drive"])
	run_combat([3], bare, bare_defender)
	var bare_fired: GameEvent = first_event_of(&"weapon_fired")
	assert_eq(bare_fired.data["rolls"], [3], "no Cargo = 1d6")
	assert_eq(int(bare_fired.data["damage"]), 3)
	assert_true(events_of(&"cargo_spent").is_empty(), "nothing to spend")


func test_aggressive_refire_chains() -> void:
	var attacker := build(&"destroyer", [&"torpedo", &"befriended_aggressive", &"warp_drive"])
	var defender := build(&"battleship", [&"warp_drive"])
	run_combat([6, 6, 2], attacker, defender)
	var fired: GameEvent = first_event_of(&"torpedo_fired")
	assert_eq(fired.data["rolls"], [6, 6, 2], "a 6 re-fires, and the re-fire can chain")
	# 14 damage: the Warp Drive (4) takes 4, the rest is lost.
	assert_eq(defender.modules[0].damage, 4)

	# Without the crew, a 6 is just a roll.
	var plain := build(&"destroyer", [&"torpedo", &"warp_drive"])
	var plain_defender := build(&"battleship", [&"warp_drive"])
	run_combat([6], plain, plain_defender)
	var plain_fired: GameEvent = first_event_of(&"torpedo_fired")
	assert_eq(plain_fired.data["rolls"], [6], "no re-fire without the Befriended Aggressive")


func test_ace_pilot_full_scenario() -> void:
	# Attacker: 2 lasers. Defender: an Ace Pilot (fighter) + Cargo.
	# Rolls: laser 5, laser 4, fighter 3.
	var attacker := build(&"battleship", [&"laser", &"laser", &"warp_drive"])
	var defender := build(&"battleship", [&"ace_pilot", &"cargo", &"warp_drive"])
	run_combat([5, 4, 3], attacker, defender)
	# Fighter damage is aimed and leads the damage order (rules 6.6).
	assert_eq(_ctx.weapon_damage.size(), 3)
	assert_eq(_ctx.weapon_damage[0]["behavior_id"], &"ace_pilot")
	assert_eq(_ctx.weapon_damage[0]["side"], 0, "the fighter hits the attacker")
	assert_eq(int(_ctx.weapon_damage[0]["amount"]), 3)
	assert_eq(_ctx.weapon_damage[1]["behavior_id"], &"laser")
	assert_eq(_ctx.weapon_damage[2]["behavior_id"], &"laser")
	# The fighter's roll IS its intercept roll.
	var fighter: GameEvent = null
	for ev in events_of(&"weapon_fired"):
		if ev.data["module_id"] == "ace_pilot":
			fighter = ev
	assert_not_null(fighter)
	assert_eq(fighter.data["rolls"], [3])
	assert_true(bool(fighter.data["reuses_intercept_roll"]))
	# Pilot kill: an enemy laser rolled 4 or more (both did).
	assert_eq(_ctx.pilot_kills.size(), 1)
	assert_eq(int(_ctx.pilot_kills[0]["ship_id"]), defender.id)
	assert_eq(int(_ctx.pilot_kills[0]["module_index"]), 0)
	# Defender leaks 5 + 4 = 9: Pilot 2, Cargo 4, Warp 3 (spread order).
	assert_eq(defender.modules[0].damage, 2, "the pilot is fully damaged by the spread")
	assert_eq(defender.modules[1].damage, 4)
	assert_eq(defender.modules[2].damage, 3)
	# Attacker leaks the fighter's 3: laser 2 + laser 1.
	assert_eq(attacker.modules[0].damage, 2)
	assert_eq(attacker.modules[1].damage, 1)
	assert_true(events_of(&"ship_destroyed").is_empty(), "9 < 18: nobody is destroyed")


func test_pilot_kill_needs_a_4_or_better() -> void:
	var attacker := build(&"battleship", [&"laser", &"laser", &"warp_drive"])
	var defender := build(&"battleship", [&"ace_pilot", &"cargo", &"warp_drive"])
	run_combat([1, 1, 3], attacker, defender)
	assert_true(_ctx.pilot_kills.is_empty(), "1 and 1 do not kill the pilot")


func test_cumulative_damage_destroys_the_ship() -> void:
	# Rules 7 + design doc DamageCapacityRule: total damage >= Hull Space.
	# The defender already carries 8 (torpedo 6, warp 2); it takes 2 more.
	var attacker := build(&"battleship", [&"laser", &"warp_drive"])
	var defender := build(&"destroyer", [&"torpedo", &"warp_drive"])
	defender.modules[0].damage = 6
	defender.modules[1].damage = 2
	run_combat([3, 2], attacker, defender)
	var out: GameEvent = first_event_of(&"ship_destroyed")
	assert_not_null(out, "8 pre-combat + 2 this combat = 10 >= 10: destroyed")
	assert_eq(int(out.data["ship_id"]), defender.id)
	assert_eq(out.data["ship_kind"], "player")
	var ended: GameEvent = _events[_events.size() - 1]
	var sides: Array = ended.data["sides"]
	assert_true(bool(sides[1]["ships"][0]["destroyed"]), "combat_ended flags it")
	assert_eq(int(sides[1]["ships"][0]["damage_taken"]), 2, "only this combat's damage is counted there")
	# The 2 landed on the Warp Drive: the torpedo module was already at capacity.
	assert_eq(defender.modules[1].damage, 4)
	assert_eq(defender.modules[0].damage, 6, "the pre-combat damage is untouched")


func test_events_round_trip_through_json() -> void:
	# The log must be a complete replay: every event of a busy combat
	# (intercepts, fighter, shields-less leaks, module damage) must
	# survive a JSON round-trip value-identically.
	var attacker := build(&"battleship", [&"laser", &"laser", &"warp_drive"])
	var defender := build(&"battleship", [&"ace_pilot", &"cargo", &"warp_drive"])
	run_combat([5, 4, 3], attacker, defender)
	assert_gt(_events.size(), 10, "the scenario is busy enough to be worth checking")
	var log: Array = []
	for i in _events.size():
		_events[i].seq = i
		log.append(_events[i].to_dict())
	var file := FileAccess.open("/tmp/opencode/combat_roundtrip.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(log))
	file.close()
	var text := FileAccess.get_file_as_string("/tmp/opencode/combat_roundtrip.json")
	var parsed: Array = JSON.parse_string(text)
	assert_eq(parsed.size(), _events.size(), "the log file parses back to the same count")
	for i in parsed.size():
		var ev: GameEvent = GameEvent.from_dict(parsed[i])
		assert_eq(ev.type, _events[i].type, "type round-trips (event %d)" % i)
		assert_eq(ev.seq, i, "seq round-trips (event %d)" % i)
		assert_eq(ev.data, _events[i].data, "payload round-trips (event %d)" % i)
