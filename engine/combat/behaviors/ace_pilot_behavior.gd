class_name AcePilotBehavior
extends WeaponBehavior
## Rules 6.6: the Ace Pilot launches a fighter that counts as a Laser
## weapon — it rolls the intercept check (rules 7.2.2: "A Launch Fighter
## also rolls here"), its roll is its damage roll, it fires first and its
## damage may be aimed at any module (the ChosenAssignmentRule path).
##
## "The module is considered damaged if an enemy Laser rolls 4 or more":
## the DamageStep applies that as a direct hit to the pilot module.
## [Judgment call] "considered damaged" = damaged outright (damage set to
## Hull Points), and the enemy's fighter counts, because it counts as a
## Laser.


func _init() -> void:
	behavior_id = &"ace_pilot"
	firing_phase = PHASE_NORMAL
	intercepts = true


func rolls_for(ctx: CombatContext, _ship: Ship, _instance: ModuleInstance) -> Array[int]:
	return [ctx.rng.roll(6)]


func damage_from_rolls(_ctx: CombatContext, _ship: Ship, rolls: Array[int]) -> int:
	return rolls[0]
