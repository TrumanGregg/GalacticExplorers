class_name SystemCardBehavior
extends RefCounted
## Per-kind rules for a system card (rules §8). Behaviors are pure: they read
## the card (and what a caller passes in) and answer questions. All numbers
## come from SystemCardData.
##
## The hooks implemented here are the ones Phase 4 (movement, ping) needs;
## the economy hooks (colonize, cargo, missions, supernova evacuation) are
## added in the phases that use them (5-6).


var card: SystemCard


func _init(c: SystemCard) -> void:
	card = c


## The behavior for a card's kind (push_error + base class on an unknown
## kind).
static func for_card(c: SystemCard) -> SystemCardBehavior:
	match c.kind:
		&"homeworld":
			return HomeworldBehavior.new(c)
		&"alien_civilization":
			return AlienCivilizationBehavior.new(c)
		&"habitable_world":
			return HabitableWorldBehavior.new(c)
		&"mining_operation":
			return MiningOperationBehavior.new(c)
		&"black_hole":
			return BlackHoleBehavior.new(c)
		&"ancient_gateway":
			return AncientGatewayBehavior.new(c)
		&"supernova":
			return SupernovaBehavior.new(c)
		&"nebula":
			return NebulaBehavior.new(c)
		&"asteroid_belt":
			return AsteroidBeltBehavior.new(c)
		&"colossal_space_battle":
			return ColossalSpaceBattleBehavior.new(c)
		_:
			push_error("SystemCardBehavior: no behavior for kind '%s'." % String(c.kind))
			return SystemCardBehavior.new(c)


## Extra warp moves when using this system to move, with an Ace Pilot aboard
## (Black Hole, §8.4a). 0 for every other kind.
func extra_move_with_ace_pilot() -> int:
	return 0


## A Gate Drive may appear at this system (§6.2, §8.4b).
func allows_gate_drive() -> bool:
	return false


## A dark-flying ship in this system may decline to be revealed by a scan
## (Nebula, §8.4d).
func may_stay_hidden_from_scan() -> bool:
	return false


## Exploring deeper in this system costs 1 turn of movement
## (Dead Alien Civilization, §8.1).
func deeper_exploration_costs_movement() -> bool:
	return false


## Damage adjustment for a space battle happening in this system
## (Asteroid Belt, §8.4e): positive for the player who knew about the
## system before this turn, negative for the opponents. 0 otherwise.
func battle_damage_adjustment(_is_known_player: bool) -> int:
	return 0
