class_name HabitableWorldBehavior
extends SystemCardBehavior
## §8.2: can be colonized with a Colonist module; a colony can refit your
## ship wholesale (the refit action itself lands in Phase 6).


func is_colonizable() -> bool:
	return true
