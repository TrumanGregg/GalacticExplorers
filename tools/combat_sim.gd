extends SceneTree
## Headless balance sim for the laser-vs-torpedo question (balance doc,
## line 50: work out the expected damage of a laser against a torpedo so
## the [OPEN] combat numbers have a baseline).
##
## Runs N combats per matchup (default 10000). Every combat is resolved
## by the CombatPipeline and its events are replayed through the
## StateReducer on a fresh GameState — exactly what the Phase 5 host
## engine will do — so the sim also exercises the reducer branches.
##
## Usage:
##   godot --headless --path . -s res://tools/combat_sim.gd [N]
##
## Per matchup it reports the intercept rate, the average damage each
## side takes, and the win/draw split (a side wins when its ship is
## destroyed and the other's is not).


const DEFAULT_RUNS := 10000
const MATCHUPS: Array[Dictionary] = [
	{
		"name": "1 laser vs 1 torpedo",
		"attacker": {"hull": "destroyer", "modules": ["torpedo", "warp_drive"]},
		"defender": {"hull": "battleship", "modules": ["laser", "warp_drive"]},
	},
	{
		"name": "2 lasers vs 1 torpedo",
		"attacker": {"hull": "destroyer", "modules": ["torpedo", "warp_drive"]},
		"defender": {"hull": "battleship", "modules": ["laser", "laser", "warp_drive"]},
	},
	{
		"name": "1 laser vs 2 torpedoes",
		"attacker": {"hull": "dreadnought", "modules": ["torpedo", "torpedo", "warp_drive"]},
		"defender": {"hull": "battleship", "modules": ["laser", "warp_drive"]},
	},
]


func _init() -> void:
	var runs := DEFAULT_RUNS
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		runs = maxi(1, int(args[0]))
	var catalog := ModuleCatalog.new()
	catalog.load_base()
	var config := load("res://data/config/default_config.tres") as GameConfig
	print("Galactic Explorers combat sim: %d runs per matchup" % runs)
	for matchup in MATCHUPS:
		_run_matchup(catalog, config, matchup, runs)
	quit()


func _run_matchup(
	catalog: ModuleCatalog, config: GameConfig, matchup: Dictionary, runs: int) -> void:
	var factory := ShipFactory.new(catalog, config)
	var torpedoes := 0
	var intercepted := 0
	var attacker_damage := 0.0
	var defender_damage := 0.0
	var attacker_wins := 0
	var defender_wins := 0
	var draws := 0
	for i in runs:
		var attacker := _build_ship(factory, matchup["attacker"])
		var defender := _build_ship(factory, matchup["defender"])
		if attacker == null or defender == null:
			push_error("combat_sim: build failed for '%s'" % String(matchup["name"]))
			return
		var side_a := CombatSide.new(0).with_ships([attacker])
		var side_b := CombatSide.new(-1).with_ships([defender])
		var ctx := CombatContext.new(side_a, side_b, GameRng.new(i))
		var events: Array[GameEvent] = CombatPipeline.new().resolve(ctx)
		var state := GameState.new()
		state.ships[attacker.id] = attacker
		state.ships[defender.id] = defender
		for ev in events:
			StateReducer.apply(state, ev)
		var stats: Dictionary = _matchup_stats(events)
		torpedoes += int(stats["torpedoes"])
		intercepted += int(stats["intercepted"])
		attacker_damage += float(stats["attacker_damage"])
		defender_damage += float(stats["defender_damage"])
		var a_out := bool(stats["attacker_destroyed"])
		var d_out := bool(stats["defender_destroyed"])
		if a_out and not d_out:
			attacker_wins += 1
		elif d_out and not a_out:
			defender_wins += 1
		else:
			draws += 1
	print("")
	print("== %s ==" % String(matchup["name"]))
	if torpedoes > 0:
		print("  intercept rate: %d of %d torpedoes (%.1f%%)" % [
			intercepted, torpedoes, 100.0 * intercepted / torpedoes,
		])
	else:
		print("  intercept rate: no torpedoes fired")
	print("  avg damage: attacker %.3f | defender %.3f" % [
		attacker_damage / runs, defender_damage / runs,
	])
	print("  outcomes: attacker wins %d | defender wins %d | draws %d (%.1f%% / %.1f%% / %.1f%%)" % [
		attacker_wins, defender_wins, draws,
		100.0 * attacker_wins / runs, 100.0 * defender_wins / runs, 100.0 * draws / runs,
	])


func _build_ship(factory: ShipFactory, spec: Dictionary) -> Ship:
	var ids: Array[StringName] = []
	var modules: Array = spec["modules"]
	for m in modules:
		ids.append(StringName(m))
	return factory.build(-1, StringName(spec["hull"]), ids, Vector2i(0, 0))


## Pulls the per-run numbers out of the event list (the same data the
## log keeps, so the sim cannot drift from what a player would see).
func _matchup_stats(events: Array[GameEvent]) -> Dictionary:
	var out := {
		"torpedoes": 0,
		"intercepted": 0,
		"attacker_damage": 0,
		"defender_damage": 0,
		"attacker_destroyed": false,
		"defender_destroyed": false,
	}
	for ev in events:
		match ev.type:
			&"torpedo_fired":
				var rolls: Array = ev.data["rolls"]
				out["torpedoes"] = int(out["torpedoes"]) + rolls.size()
			&"intercept_roll":
				if bool(ev.data["hit"]):
					out["intercepted"] = int(out["intercepted"]) + 1
			&"combat_ended":
				var sides: Array = ev.data["sides"]
				for side_index in sides.size():
					var ships: Array = sides[side_index]["ships"]
					for s in ships:
						if side_index == 0:
							out["attacker_damage"] = int(s["damage_taken"])
							out["attacker_destroyed"] = bool(s["destroyed"])
						else:
							out["defender_damage"] = int(s["damage_taken"])
							out["defender_destroyed"] = bool(s["destroyed"])
	return out
