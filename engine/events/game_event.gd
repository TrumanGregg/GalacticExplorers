class_name GameEvent
extends RefCounted
## A single state change in the game. Events are the only way state changes
## (see StateReducer), and the only thing that crosses the network or is
## written to a log.
##
## `audience` controls who may see the event: empty means every player.
## Ping reveals and other hidden information use per-player audiences so
## secrets never leak into another player's projection (see Step 4).


var seq: int = 0
var type: StringName = &""
## Payload data. Keep it to plain values (int, String, Vector2i, Array,
## Dictionary) so it survives JSON round-trips (see JsonUtil).
var data: Dictionary = {}
## Player ids allowed to see this event. Empty = all players.
var audience: Array[int] = []


func _init(event_type: StringName) -> void:
	type = event_type


func with_data(payload: Dictionary) -> GameEvent:
	data = payload
	return self


func with_audience(ids: Array[int]) -> GameEvent:
	audience = ids
	return self


func is_visible_to(player_id: int) -> bool:
	return audience.is_empty() or audience.has(player_id)


func to_dict() -> Dictionary:
	return {
		"seq": seq,
		"type": String(type),
		"data": JsonUtil.encode_value(data),
		"audience": Array(audience),
	}


static func from_dict(d: Dictionary) -> GameEvent:
	var ev := GameEvent.new(StringName(d["type"]))
	ev.seq = int(d["seq"])
	ev.data = JsonUtil.decode_value(d["data"])
	var aud: Array[int] = []
	for id in d.get("audience", []):
		aud.append(int(id))
	ev.audience = aud
	return ev
