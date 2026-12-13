class_name CombatPipeline
extends RefCounted
## The ordered combat sequence (design doc 4.5):
## torpedoes -> intercepts -> damage -> shields -> hull assignment.
##
## The pipeline is a ledger: it never mutates Ships. It emits events;
## the StateReducer applies them (events are the only way state
## changes). resolve() returns the events; the host engine (Phase 5)
## feeds them through the reducer exactly once and assigns their seq
## when it appends them to the log.
##
## Steps run in rules order (7.2); destruction is checked once, at the
## end, so a ship destroyed this combat still lands the rest of its
## rolls (the doc does not say damage stops mid-combat).


var destruction_rule: ShipDestructionRule


func _init() -> void:
	destruction_rule = ShipDestructionRule.new()


## Runs the full combat and returns the events it produced
## (`combat_started` first, `combat_ended` last).
func resolve(ctx: CombatContext) -> Array[GameEvent]:
	ctx.emit(&"combat_started", {
		"side_0": ctx.sides[0].ship_ids(),
		"side_1": ctx.sides[1].ship_ids(),
	})
	for step in steps():
		step.run(ctx)
	_check_destruction(ctx)
	ctx.emit(&"combat_ended", {"sides": _sides_summary(ctx)})
	return ctx.events


func steps() -> Array[CombatStep]:
	return [
		TorpedoStep.new(),
		InterceptStep.new(),
		DamageStep.new(),
		ShieldStep.new(),
		HullAssignmentStep.new(),
	]


func _check_destruction(ctx: CombatContext) -> void:
	for side in ctx.sides:
		for ship in side.ships:
			if ship.id in ctx.ships_destroyed:
				continue
			if not destruction_rule.is_destroyed(ship, ctx):
				continue
			ctx.ships_destroyed.append(ship.id)
			ctx.emit(&"ship_destroyed", {
				"ship_id": ship.id,
				"owner_id": ship.owner_id,
				"ship_kind": String(ship.ship_kind),
			})


## Per-side summary for `combat_ended`: who took how much, who is out.
func _sides_summary(ctx: CombatContext) -> Array:
	var out: Array = []
	for side in ctx.sides:
		var ships: Array = []
		for ship in side.ships:
			ships.append({
				"ship_id": ship.id,
				"damage_taken": ctx.damage_taken_this_combat(ship),
				"destroyed": ship.id in ctx.ships_destroyed,
			})
		out.append({"ships": ships})
	return out
