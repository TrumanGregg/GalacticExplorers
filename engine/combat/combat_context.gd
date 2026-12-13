class_name CombatContext
extends RefCounted
## The shared state one combat pipeline run reads and updates (design doc
## 4.5): the two sides (lists of ships, rules 7.1), the rng, the effect
## collector and the events the run produces.
##
## The context is a ledger: steps record rolls, intercepts and damage
## here, and nothing on the Ships is mutated until the events are fed
## through the StateReducer (events are the only way state changes).
## Every roll goes through `rng` and is recorded in an event, so the log
## is a complete replay.
##
## Side 0 is the "attacker" by convention: it fires first in each step,
## and asymmetric rules (the Asteroid Belt's +1 / -1) key off it.


const INTERCEPT_MIN := 5  # rules 7.2.2: intercept on 5 or 6
const FIGHTER_KILL_MIN := 4  # rules 6.6: enemy Laser roll of 4 or more


var sides: Array[CombatSide]
var rng: GameRng
## Ruleset config (hull space, shield tiers); null = base rules.
var config: GameConfig = null
var collector: EffectCollector
var events: Array[GameEvent] = []

## The Cargo each ship's Nano Swarm spends to amplify (ship_id -> int);
## ships without an entry spend all their Cargo (NanoSwarmBehavior).
var swarm_cargo_spent: Dictionary = {}
## Where leaked damage lands (rules 7.2.4/7.3): a swappable policy.
## The default spreads; a firer aiming torpedo/fighter damage sets a
## ChosenAssignmentRule's aim for its side in `chosen_assignments`.
var assignment_rule: DamageAssignmentRule = SpreadAssignmentRule.new()
## The firer's aim for one side's leaked damage
## (side_index -> flat list of {ship_id, module_index, amount}); the
## UI (Phase 5) sets it before resolve(). A side without an entry uses
## assignment_rule.
var chosen_assignments: Dictionary = {}

# -- ledger (internal; order is deterministic and tests rely on it) --
## {side, ship_id, module_index, module_id, rolls: Array[int], intercepted: bool}
var torpedo_hits: Array = []
## {side, ship_id, module_index, module_id, roll, hit, torpedo: hit entry or {} }
var intercept_rolls: Array = []
## {side, from_ship_id, from_module_index, behavior_id, amount, aimed: bool}
## `side` is the side TAKING the damage (the ShieldStep keys off it);
## the firer is `from_ship_id`. Order: torpedo hits (firing order), then
## fighter damage, then the remaining normal weapons in ship/module
## order — the ShieldStep applies damage in exactly that order.
var weapon_damage: Array = []
## {side, ship_id, module_index} — Ace Pilot modules hit by a 4+ roll.
var pilot_kills: Array = []
## Per side: damage that passed the shields (index = side).
var leaks: Array[int] = [0, 0]
## {ship_id, module_index, amount} — final hits on modules.
var module_hits: Array = []
## {ship_id, amount} — Nano Swarm Cargo consumed.
var cargo_spent: Array = []
## Module damage ledger: "shipId_index" -> added damage.
var _module_ledger: Dictionary = {}
var ships_destroyed: Array[int] = []


func _init(side_a: CombatSide, side_b: CombatSide, game_rng: GameRng) -> void:
	sides = [side_a, side_b]
	rng = game_rng
	collector = EffectCollector.new(sides)
	collector.collect()


func side_index_of(ship_id: int) -> int:
	for i in range(sides.size()):
		for s in sides[i].ships:
			if s.id == ship_id:
				return i
	return -1


func ship_of(ship_id: int) -> Ship:
	for s in sides:
		for ship in s.ships:
			if ship.id == ship_id:
				return ship
	return null


## Operable modules of one behavior on one side, in deterministic order
## (ships in list order, modules in list order). Entry:
## {ship, index, instance}.
func modules_with_behavior(side_index: int, behavior_id: StringName) -> Array:
	var out: Array = []
	for ship in sides[side_index].ships:
		for i in range(ship.modules.size()):
			var inst: ModuleInstance = ship.modules[i]
			if inst.data.behavior_id != behavior_id or not inst.is_operable():
				continue
			out.append({"ship": ship, "index": i, "instance": inst})
	return out


## All Cargo aboard a ship (sum over its Cargo modules).
func total_cargo(ship: Ship) -> int:
	var total := 0
	for m in ship.modules:
		total += m.cargo
	return total


func add_module_damage(ship_id: int, module_index: int, amount: int) -> void:
	var key := "%d_%d" % [ship_id, module_index]
	_module_ledger[key] = int(_module_ledger.get(key, 0)) + amount


## Module damage after this combat (pre-combat damage + ledger).
func post_combat_damage(ship_id: int, module_index: int) -> int:
	var ship := ship_of(ship_id)
	if ship == null or module_index >= ship.modules.size():
		return 0
	var key := "%d_%d" % [ship_id, module_index]
	return ship.modules[module_index].damage + int(_module_ledger.get(key, 0))


## Damage a ship takes this combat (ledger only).
func damage_taken_this_combat(ship: Ship) -> int:
	var total := 0
	for i in range(ship.modules.size()):
		var key := "%d_%d" % [ship.id, i]
		total += int(_module_ledger.get(key, 0))
	return total


func emit(event_type: StringName, data: Dictionary) -> void:
	events.append(GameEvent.new(event_type).with_data(data))
