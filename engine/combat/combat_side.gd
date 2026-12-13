class_name CombatSide
extends RefCounted
## One side of a combat: all allied ships fire together as one force
## (rules 7.1: aliens, pirates, colonial detachments, merchant ships and
## faction fleets are summed per side). Sides are lists from day one, so
## the [OPEN] multi-ship combat rules can be added later without
## rewriting the pipeline.


var owner_id: int  # player id, or -1 for alien / pirate / merchant forces
var ships: Array[Ship] = []


func _init(owner: int = -1) -> void:
	owner_id = owner


func with_ships(ship_list: Array[Ship]) -> CombatSide:
	ships = ship_list
	return self


func ship_ids() -> Array[int]:
	var ids: Array[int] = []
	for s in ships:
		ids.append(s.id)
	return ids


## True when this side has an operable instance of the module type.
func has_operable_module(module_id: StringName) -> bool:
	for s in ships:
		for m in s.modules:
			if m.data.id == module_id and m.is_operable():
				return true
	return false


## True when any ship on this side is of the given kind (rules 7.1
## presets; see Ship.ship_kind).
func has_ship_kind(kind: StringName) -> bool:
	for s in ships:
		if s.ship_kind == kind:
			return true
	return false
