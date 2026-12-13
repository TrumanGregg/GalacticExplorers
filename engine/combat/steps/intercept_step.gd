class_name InterceptStep
extends CombatStep
## Rules 7.2.2: lasers check to intercept torpedoes, hit on 5 or 6; a
## Launch Fighter (Ace Pilot) rolls here too.
##
## Each interceptor rolls exactly once per combat, and that roll is also
## its damage roll (rules 7.2.3). A successful roll intercepts the first
## unintercepted enemy torpedo. [Judgment call] 1:1 — one interceptor
## cancels one torpedo; the doc does not say one laser can save several,
## and the single-roll rule (its roll doubles as its damage roll) fits
## one check per weapon.
##
## Roll order: side 0 then side 1, ships in list order, modules in list
## order.


func run(ctx: CombatContext) -> void:
	for side_index in range(ctx.sides.size()):
		for ship in ctx.sides[side_index].ships:
			for i in range(ship.modules.size()):
				var inst: ModuleInstance = ship.modules[i]
				if not inst.is_operable():
					continue
				var behavior := WeaponBehavior.for_behavior_id(inst.data.behavior_id)
				if behavior == null or not behavior.intercepts:
					continue
				var roll := ctx.rng.roll(6)
				var torpedo: Dictionary = {}
				if roll >= CombatContext.INTERCEPT_MIN:
					torpedo = _first_unintercepted(ctx, 1 - side_index)
					if not torpedo.is_empty():
						torpedo["intercepted"] = true
				var rec := {
					"side": side_index,
					"ship_id": ship.id,
					"module_index": i,
					"module_id": inst.data.id,
					"roll": roll,
					"hit": not torpedo.is_empty(),
					"torpedo": torpedo,
				}
				ctx.intercept_rolls.append(rec)
				ctx.emit(&"intercept_roll", {
					"side": side_index,
					"ship_id": ship.id,
					"module_id": String(inst.data.id),
					"roll": roll,
					"hit": not torpedo.is_empty(),
					"torpedo_ship_id": int(torpedo.get("ship_id", -1)),
					"torpedo_module_id": String(torpedo.get("module_id", "")),
					"torpedo_rolls": torpedo.get("rolls", []),
				})


## The first torpedo inbound to `side` that no interceptor caught.
func _first_unintercepted(ctx: CombatContext, side: int) -> Dictionary:
	for hit in ctx.torpedo_hits:
		if int(hit["side"]) == side and not bool(hit["intercepted"]):
			return hit
	return {}
