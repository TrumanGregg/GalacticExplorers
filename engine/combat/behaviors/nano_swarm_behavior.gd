class_name NanoSwarmBehavior
extends WeaponBehavior
## Rules 11.1: the Nano Swarm spends the ship's Cargo to amplify — no
## Cargo = 1d6, 1 Cargo = 2d6 x 2, 2 Cargo = 3d6 x 3, and so on.
##
## [Judgment call] the swarm fires in the normal step (rules 7.2.3): the
## doc never puts it in the torpedo step and gives it no intercept rule.
## The spent Cargo is consumed (event `cargo_spent`, applied to the ship's
## Cargo modules in order by the reducer).


func _init() -> void:
	behavior_id = &"nano_swarm"
	firing_phase = PHASE_NORMAL
	is_projectile = true


## The Cargo the pilot amplifies with: the context's explicit choice, or
## all available Cargo by default.
func cargo_spent(ctx: CombatContext, ship: Ship) -> int:
	var available := ctx.total_cargo(ship)
	var chosen: int = int(ctx.swarm_cargo_spent.get(ship.id, available))
	return clampi(chosen, 0, available)


func rolls_for(ctx: CombatContext, ship: Ship, _instance: ModuleInstance) -> Array[int]:
	var n := 1 + cargo_spent(ctx, ship)
	return ctx.rng.roll_n(n, 6)


func damage_from_rolls(ctx: CombatContext, ship: Ship, rolls: Array[int]) -> int:
	var total := 0
	for r in rolls:
		total += r
	return total * (1 + cargo_spent(ctx, ship))


func spent_cargo(ctx: CombatContext, ship: Ship) -> int:
	return cargo_spent(ctx, ship)
