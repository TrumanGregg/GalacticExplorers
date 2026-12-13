class_name ShieldStep
extends CombatStep
## Rules 7.2.4: shields absorb damage; any excess goes to the hull.
##
## Per-weapon conversion (rules 6.3/6.5): lasers and the fighter deal
## half damage to shields, rounded down; railguns deal double. The
## conversion scales the damage the shields engage — with no operable
## shield there is no conversion and the full damage leaks (a railgun
## against a spent shield can leak its doubled remainder).
##
## [Judgment call] absorbed damage damages the shield module: "shields
## are destroyed for future combats" (rules 7.3) is the damage
## consequence of a shield module, so absorption adds to the module's
## damage in ship/module order. A module damaged this way keeps
## absorbing its remaining points for the rest of THIS combat — the
## doc scopes the destruction to future combats — and stops from the
## next one (is_operable() gates the pool).
##
## Damage is applied in weapon_damage order (torpedoes first, fighter,
## then normal weapons), which decides which shield module absorbs what.


func run(ctx: CombatContext) -> void:
	for side_index in range(ctx.sides.size()):
		var shields: Array = []
		for ship in ctx.sides[side_index].ships:
			for i in range(ship.modules.size()):
				var inst: ModuleInstance = ship.modules[i]
				if inst.data.behavior_id != &"shield" or not inst.is_operable():
					continue
				shields.append({
					"ship": ship,
					"index": i,
					"instance": inst,
					"points_left": inst.data.shield_points,
					"absorbed": 0,
				})
		var total_absorbed := 0
		var total_leaked := 0
		# The conversion applies to damage the shields engage: with no
		# operable shield there is nothing to halve / double, so the
		# full damage leaks to the hull.
		var has_shields := not shields.is_empty()
		for dmg in ctx.weapon_damage:
			if int(dmg["side"]) != side_index:
				continue
			var amount := int(dmg["amount"])
			var behavior_id: StringName = dmg["behavior_id"]
			if has_shields:
				if behavior_id == &"laser" or behavior_id == &"ace_pilot":
					amount /= 2  # half damage to shields, rounded down
				elif behavior_id == &"railgun":
					amount *= 2  # double damage to shields
			for s in shields:
				if amount <= 0:
					break
				var take := mini(amount, int(s["points_left"]))
				if take <= 0:
					continue
				s["points_left"] -= take
				s["absorbed"] += take
				amount -= take
				total_absorbed += take
			total_leaked += amount
		ctx.leaks[side_index] += total_leaked
		_apply(ctx, side_index, shields, total_absorbed, total_leaked)


func _apply(ctx: CombatContext, side_index: int, shields: Array,
		total_absorbed: int, total_leaked: int) -> void:
	var modules_out: Array = []
	for s in shields:
		if int(s["absorbed"]) <= 0:
			continue
		var inst: ModuleInstance = s["instance"]
		var ship: Ship = s["ship"]
		var destroyed := inst.is_damaged_now(inst.damage + int(s["absorbed"]))
		ctx.add_module_damage(ship.id, int(s["index"]), int(s["absorbed"]))
		modules_out.append({
			"ship_id": ship.id,
			"module_index": int(s["index"]),
			"module_id": String(inst.data.id),
			"absorbed": int(s["absorbed"]),
			"destroyed": destroyed,
		})
	ctx.emit(&"shield_absorbed", {
		"side": side_index,
		"absorbed": total_absorbed,
		"leaked": total_leaked,
		"modules": modules_out,
	})
