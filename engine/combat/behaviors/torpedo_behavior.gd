class_name TorpedoBehavior
extends WeaponBehavior
## Rules 7.2.1: torpedoes fire first, 1d6 per module; each roll is one
## torpedo. Rules 6.6 (Befriended Aggressive): "Torpedoes fire again on a
## roll of 6 or more" — [judgment call] a 6 fires another shot and a
## streak of 6s chains, because each re-fired shot is itself a roll.


func _init() -> void:
	behavior_id = &"torpedo"
	firing_phase = PHASE_TORPEDO
	is_projectile = true


func rolls_for(ctx: CombatContext, ship: Ship, _instance: ModuleInstance) -> Array[int]:
	var side_index := ctx.side_index_of(ship.id)
	var re_fire := ctx.collector.query(side_index, &"torpedo_refire", 0, ctx) > 0
	var rolls: Array[int] = []
	var roll := ctx.rng.roll(6)
	rolls.append(roll)
	while re_fire and roll >= 6:
		roll = ctx.rng.roll(6)
		rolls.append(roll)
	return rolls
