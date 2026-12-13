class_name RailgunBehavior
extends WeaponBehavior
## Rules 7.2.3: 1d6 per railgun. The `railgun_roll` modifier hook applies
## to the raw roll: Adamantium Armor (alien technology) makes railguns
## roll 1d6-2 against the armoured side, -2 more per additional armor —
## the EffectCollector carries it when that tech exists. Damage is floored
## at 0. Railguns deal double damage to shields (rules 6.3) — the
## ShieldStep applies that conversion.


func _init() -> void:
	behavior_id = &"railgun"
	firing_phase = PHASE_NORMAL
	is_projectile = true


func rolls_for(ctx: CombatContext, ship: Ship, _instance: ModuleInstance) -> Array[int]:
	var raw := ctx.rng.roll(6)
	var side_index := ctx.side_index_of(ship.id)
	var adjusted := ctx.collector.query(side_index, &"railgun_roll", raw, ctx)
	return [maxi(0, adjusted)]


func damage_from_rolls(_ctx: CombatContext, _ship: Ship, rolls: Array[int]) -> int:
	return rolls[0]
