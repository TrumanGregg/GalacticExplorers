class_name HullAssignmentStep
extends CombatStep
## Rules 7.2.4: excess damage goes to the hull and must be applied to
## non-drive systems first. Rules 7.3: damage can be spread among
## modules; a module that takes damage equal to its Hull Points is
## damaged and inoperable, with all the consequences (cargo destroyed,
## detachments destroyed, weapons silent, shields gone for future
## combats, crew effects off, sensors passive).
##
## Where the damage lands is the DamageAssignmentRule policy (default:
## spread; a firer's aim: ChosenAssignmentRule).
##
## Rules 6.6: an Ace Pilot module shot by a 4+ enemy Laser/fighter roll
## is damaged here as a direct hit (it bypasses shields and assignment).


func run(ctx: CombatContext) -> void:
	for side_index in range(ctx.sides.size()):
		var leaked := int(ctx.leaks[side_index])
		if leaked > 0:
			var rule: DamageAssignmentRule = ctx.assignment_rule
			if ctx.chosen_assignments.has(side_index):
				# The firer aimed (rules 6.3 torpedo / 6.6 fighter).
				rule = ChosenAssignmentRule.new(ctx.chosen_assignments[side_index])
			ctx.module_hits.append_array(rule.assign(ctx, side_index, leaked))
		for kill in ctx.pilot_kills:
			if int(kill["side"]) != side_index:
				continue
			var ship_id := int(kill["ship_id"])
			var index := int(kill["module_index"])
			# The spread/aim of THIS step has queued hits that
			# post_combat_damage does not see yet (they are applied in
			# _apply): count them, so the top-up only covers the gap.
			var queued := 0
			for h in ctx.module_hits:
				if int(h["ship_id"]) == ship_id and int(h["module_index"]) == index:
					queued += int(h["amount"])
			var post := ctx.post_combat_damage(ship_id, index) + queued
			var ship := ctx.ship_of(ship_id)
			var need := ship.modules[index].data.hull_points - post
			if need > 0:
				ctx.module_hits.append({
					"ship_id": ship_id,
					"module_index": index,
					"amount": need,
				})
	_apply(ctx)


func _apply(ctx: CombatContext) -> void:
	for hit in ctx.module_hits:
		var ship_id := int(hit["ship_id"])
		var index := int(hit["module_index"])
		var amount := int(hit["amount"])
		var ship := ctx.ship_of(ship_id)
		var inst: ModuleInstance = ship.modules[index]
		var now := ctx.post_combat_damage(ship_id, index) + amount
		var destroyed := inst.is_damaged_now(now)
		ctx.add_module_damage(ship_id, index, amount)
		ctx.emit(&"module_damaged", {
			"ship_id": ship_id,
			"module_index": index,
			"module_id": String(inst.data.id),
			"damage_added": amount,
			"damage_now": now,
			"destroyed": destroyed,
			"cargo_lost": inst.cargo if destroyed else 0,
			"detachments_lost": inst.detachments if destroyed else 0,
		})
