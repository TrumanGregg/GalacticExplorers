class_name LaserBehavior
extends WeaponBehavior
## Rules 7.2: a laser rolls once in step 2; a 5 or 6 intercepts one
## torpedo, and that same roll is its damage roll in step 3 (rules
## 7.2.3: "Lasers use their intercept roll as their damage roll").
## Lasers deal half damage to shields, rounded down (rules 6.3/6.5) —
## the ShieldStep applies that conversion.


func _init() -> void:
	behavior_id = &"laser"
	firing_phase = PHASE_NORMAL
	intercepts = true


func rolls_for(ctx: CombatContext, _ship: Ship, _instance: ModuleInstance) -> Array[int]:
	return [ctx.rng.roll(6)]


func damage_from_rolls(_ctx: CombatContext, _ship: Ship, rolls: Array[int]) -> int:
	return rolls[0]
