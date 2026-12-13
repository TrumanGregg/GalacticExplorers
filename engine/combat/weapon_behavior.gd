class_name WeaponBehavior
extends RefCounted
## Strategy for one weapon kind in combat (design doc 4.5): a torpedo,
## laser, railgun, nano swarm and the Ace Pilot's fighter are classes,
## not branches in a giant function. A new weapon adds a subclass and one
## line in the registry.
##
## Behaviors are stateless: everything a roll depends on (crew modifiers,
## cargo spent, previous rolls) comes from the CombatContext.

const PHASE_TORPEDO := 0  # fires in step 1 (rules 7.2.1)
const PHASE_NORMAL := 1  # fires in step 3 (rules 7.2.3)

var behavior_id: StringName
var firing_phase: int = PHASE_NORMAL
## Rolls an intercept check in step 2 (rules 7.2.2). Lasers and the
## Launch Fighter do; that roll doubles as the weapon's damage roll.
var intercepts: bool = false
## Projectile weapons (Torpedo, Railgun, Nano Swarm) take the Befriended
## Fallen's +1; beams (Laser, fighter) do not. [Judgment call] the rules
## say "projectile weapons" without listing them; beams are the only
## non-projectiles in the game.
var is_projectile: bool = false


## Raw dice rolls for one firing. Every roll goes through ctx.rng.
func rolls_for(_ctx: CombatContext, _ship: Ship, _instance: ModuleInstance) -> Array[int]:
	return []


## Total damage from the rolls (amplification happens here).
func damage_from_rolls(_ctx: CombatContext, _ship: Ship, rolls: Array[int]) -> int:
	var total := 0
	for r in rolls:
		total += r
	return total


## Cargo this firing consumes (the Nano Swarm's amplification); the
## DamageStep records it in a `cargo_spent` event.
func spent_cargo(_ctx: CombatContext, _ship: Ship) -> int:
	return 0


static func for_behavior_id(id: StringName) -> WeaponBehavior:
	match id:
		&"torpedo":
			return TorpedoBehavior.new()
		&"laser":
			return LaserBehavior.new()
		&"railgun":
			return RailgunBehavior.new()
		&"nano_swarm":
			return NanoSwarmBehavior.new()
		&"ace_pilot":
			return AcePilotBehavior.new()
	return null
