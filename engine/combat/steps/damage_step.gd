class_name DamageStep
extends CombatStep
## Rules 7.2.3: lasers and railguns deal damage, 1d6 per module; lasers
## use their intercept roll as their damage roll (no second roll). The
## Nano Swarm amplifies with spent Cargo (Nd6 x N, rules 11.1).
##
## Ledger order (the ShieldStep applies damage in exactly this order):
## torpedo hits in firing order, then the Ace Pilot's fighter damage
## ("may fire first", rules 6.6), then the remaining normal weapons in
## ship/module order.
##
## Rules 6.6: "The module is considered damaged if an enemy Laser rolls
## 4 or more" — applied here as a direct hit on the pilot module (it
## bypasses shields and assignment; see HullAssignmentStep).


func run(ctx: CombatContext) -> void:
	_1_torpedo_damage(ctx)
	_2_fighter_damage(ctx)
	_3_normal_damage(ctx)
	_4_pilot_kills(ctx)


func _1_torpedo_damage(ctx: CombatContext) -> void:
	for hit in ctx.torpedo_hits:
		if bool(hit["intercepted"]):
			continue
		var side := 1 - int(hit["side"])  # hits the other side
		var amount := 0
		for r in hit["rolls"]:
			amount += int(r)
		# The Fallen crew is aboard the FIRING ship.
		amount = ctx.collector.query(int(hit["side"]), &"projectile_damage", amount, ctx)
		ctx.weapon_damage.append({
			"side": side,
			"from_ship_id": hit["ship_id"],
			"from_module_index": hit["module_index"],
			"behavior_id": &"torpedo",
			"amount": amount,
			"aimed": true,
		})


## The fighter counts as a Laser (rules 6.6): its damage is its intercept
## roll, and it fires first, with the firer choosing where it lands.
func _2_fighter_damage(ctx: CombatContext) -> void:
	for rec in ctx.intercept_rolls:
		if rec["module_id"] != &"ace_pilot":
			continue
		var side := 1 - int(rec["side"])  # the fighter hits the other side
		# Its roll is the intercept roll (rules 6.6: counts as a Laser).
		_aimed_damage(ctx, side, int(rec["side"]), rec, &"ace_pilot", int(rec["roll"]), [int(rec["roll"])], true)


## Lasers (saved intercept roll), railguns and nano swarms (fresh rolls).
func _3_normal_damage(ctx: CombatContext) -> void:
	for side_index in range(ctx.sides.size()):
		for ship in ctx.sides[side_index].ships:
			for i in range(ship.modules.size()):
				var inst: ModuleInstance = ship.modules[i]
				if not inst.is_operable():
					continue
				var behavior := WeaponBehavior.for_behavior_id(inst.data.behavior_id)
				if behavior == null or behavior.firing_phase != WeaponBehavior.PHASE_NORMAL:
					continue
				if inst.data.behavior_id == &"ace_pilot":
					continue  # added in _2
				var rolls: Array[int]
				var reused := false
				if behavior.intercepts:
					rolls = [_saved_intercept_roll(ctx, ship.id, i)]
					reused = true
				else:
					rolls = behavior.rolls_for(ctx, ship, inst)
				var amount := behavior.damage_from_rolls(ctx, ship, rolls)
				if behavior.is_projectile:
					# The Fallen crew is aboard the FIRING ship.
					amount = ctx.collector.query(side_index, &"projectile_damage", amount, ctx)
				var spent := behavior.spent_cargo(ctx, ship)
				if spent > 0:
					ctx.cargo_spent.append({"ship_id": ship.id, "amount": spent})
					ctx.emit(&"cargo_spent", {"ship_id": ship.id, "amount": spent})
				var target := 1 - side_index
				_aimed_damage(ctx, target, side_index, _rec_for(ship, i), inst.data.behavior_id, amount, rolls, reused)


## `target` is the side taking the damage (the ledger / ShieldStep key);
## `firing` is the side of the weapon (the `weapon_fired` event key —
## actor events always name the actor's side).
func _aimed_damage(ctx: CombatContext, target: int, firing: int, rec: Dictionary,
		behavior_id: StringName, amount: int, rolls: Array[int] = [], reused: bool = false) -> void:
	ctx.weapon_damage.append({
		"side": target,
		"from_ship_id": rec["ship_id"],
		"from_module_index": rec["module_index"],
		"behavior_id": behavior_id,
		"amount": amount,
		"aimed": behavior_id == &"ace_pilot" or behavior_id == &"torpedo",
	})
	if not rolls.is_empty() or reused:
		ctx.emit(&"weapon_fired", {
			"side": firing,
			"ship_id": rec["ship_id"],
			"module_id": String(rec["module_id"]),
			"rolls": rolls,
			"damage": amount,
			"reuses_intercept_roll": reused,
		})


## The fighter's / laser's saved intercept roll (step 2 ran for every
## operable interceptor).
func _saved_intercept_roll(ctx: CombatContext, ship_id: int, module_index: int) -> int:
	for rec in ctx.intercept_rolls:
		if int(rec["ship_id"]) == ship_id and int(rec["module_index"]) == module_index:
			return int(rec["roll"])
	return 1


func _rec_for(ship: Ship, i: int) -> Dictionary:
	var inst: ModuleInstance = ship.modules[i]
	return {"ship_id": ship.id, "module_index": i, "module_id": inst.data.id}


## Rules 6.6: the Ace Pilot module is damaged if an enemy Laser (or
## fighter — it counts as a Laser) rolls 4 or more.
func _4_pilot_kills(ctx: CombatContext) -> void:
	for side_index in range(ctx.sides.size()):
		for entry in ctx.modules_with_behavior(side_index, &"ace_pilot"):
			var shot := false
			for rec in ctx.intercept_rolls:
				if int(rec["side"]) != 1 - side_index:
					continue
				if rec["module_id"] != &"laser" and rec["module_id"] != &"ace_pilot":
					continue
				if int(rec["roll"]) >= CombatContext.FIGHTER_KILL_MIN:
					shot = true
			if shot:
				ctx.pilot_kills.append({
					"side": side_index,
					"ship_id": entry["ship"].id,
					"module_index": entry["index"],
				})
