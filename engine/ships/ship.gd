class_name Ship
extends RefCounted
## A ship. Step 1 only tracks identity and position so the event pipeline
## can be tested end to end; hull, modules and damage arrive in Step 2.
##
## No class hierarchy: pirates, merchants and alien ships are ships built
## from preset data (Step 3), not subclasses.


var id: int
var owner_id: int
var square: Vector2i


func _init(ship_id: int, owner: int, at_square: Vector2i) -> void:
	id = ship_id
	owner_id = owner
	square = at_square
