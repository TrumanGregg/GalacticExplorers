class_name Ship
extends RefCounted
## A ship: identity, position, hull type and equipped modules.
##
## `hull` and each module's `data` are shared read-only Resources (data/).
## Runtime state — damage, cargo, detachments — lives on this ship and its
## ModuleInstances; a ship never writes back into the shared Resources, so
## two ships built from the same data stay independent.
##
## No class hierarchy: pirates, merchants and alien ships are ships built
## from preset data (Step 3), not subclasses.


var id: int
var owner_id: int
var square: Vector2i
## Square this ship started the turn on (set from the ship_moved "from").
var previous_square: Vector2i = Vector2i(-1, -1)
## "player" or the preset's kind ("pirate", "merchant" — rules 7.1).
## Preset ships are ships from data, not subclasses (design doc 4.8).
var ship_kind: StringName = &"player"
var hull: HullData
var modules: Array[ModuleInstance] = []


func _init(ship_id: int, owner: int, at_square: Vector2i) -> void:
	id = ship_id
	owner_id = owner
	square = at_square


## Hull Space occupied by the equipped modules (rules 6.1).
func hull_points_used() -> int:
	var total := 0
	for m in modules:
		total += m.data.hull_points
	return total


## Hull Space left, with the gametest overlay applied (balance doc, Section 1).
func free_hull_space(config: GameConfig) -> int:
	if hull == null:
		return 0
	return hull.effective_space(config) - hull_points_used()


## The equipped instances of a module kind (e.g. &"weapon", &"drive").
func instances_of_kind(kind: StringName) -> Array[ModuleInstance]:
	var out: Array[ModuleInstance] = []
	for m in modules:
		if m.data.kind == kind:
			out.append(m)
	return out
