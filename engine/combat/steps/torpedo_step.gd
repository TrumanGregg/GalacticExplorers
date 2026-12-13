class_name TorpedoStep
extends CombatStep
## Rules 7.2.1: torpedoes fire first, 1d6 per module. Each roll is one
## torpedo; the Befriended Aggressive re-fire (6 or more) chains inside
## the behavior. Every roll is recorded so the intercept step knows what
## is inbound and the log keeps every die.


func run(ctx: CombatContext) -> void:
	var behavior := WeaponBehavior.for_behavior_id(&"torpedo")
	for side_index in range(ctx.sides.size()):
		for entry in ctx.modules_with_behavior(side_index, &"torpedo"):
			var ship: Ship = entry["ship"]
			var inst: ModuleInstance = entry["instance"]
			var rolls: Array[int] = behavior.rolls_for(ctx, ship, inst)
			var hit := {
				"side": side_index,
				"ship_id": ship.id,
				"module_index": entry["index"],
				"module_id": inst.data.id,
				"rolls": rolls,
				"intercepted": false,
			}
			ctx.torpedo_hits.append(hit)
			ctx.emit(&"torpedo_fired", {
				"side": side_index,
				"ship_id": ship.id,
				"module_id": String(inst.data.id),
				"rolls": rolls,
			})
