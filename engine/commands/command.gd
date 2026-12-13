class_name Command
extends RefCounted
## A player's intent for the current phase. A command changes nothing by
## itself: the phase validates it (specs) and stores it hidden, then resolves
## all players' commands together.
##
## Rebuild commands from dictionaries with CommandRegistry.build (e.g. from
## the network or a saved log). The host always overwrites player_id from the
## sender identity; never trust a client-supplied id.


var player_id: int
var type: StringName


func _init(pid: int, command_type: StringName) -> void:
	player_id = pid
	type = command_type


func to_dict() -> Dictionary:
	return {"type": String(type), "player_id": player_id}
