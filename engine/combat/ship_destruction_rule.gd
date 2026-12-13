class_name ShipDestructionRule
extends RefCounted
## [OPEN] "Total damage a ship can take" (rules doc; design doc's
## DamageCapacityRule): default is "Equals Hull Space". A ship is
## destroyed when its total module damage — pre-combat damage plus
## everything it took this combat — reaches its effective hull space
## (the gametest overlay's doubling rides in via effective_space()).
##
## The CombatPipeline checks it once, at the end of resolve(); removal
## from the map and any rebuy come in Phase 6. The pipeline marks the
## ship with a `ship_destroyed` event and keeps fighting for the rest
## of the combat (the doc does not say damage stops mid-combat).
## Swappable: a different capacity formula is a different class.


func is_destroyed(ship: Ship, ctx: CombatContext) -> bool:
	if ship.hull == null:
		return false
	return total_damage_taken(ship, ctx) >= ship.hull.effective_space(ctx.config)


## Pre-combat module damage plus this combat's ledger. Ships are not
## mutated during resolve(), so the module damage is exactly the
## pre-combat amount.
static func total_damage_taken(ship: Ship, ctx: CombatContext) -> int:
	var pre := 0
	for m in ship.modules:
		pre += m.damage
	return pre + ctx.damage_taken_this_combat(ship)
