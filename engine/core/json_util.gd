class_name JsonUtil
extends RefCounted
## Helpers for making engine data JSON-safe (logs, replays, network).
##
## JSON cannot store Vector2i (or Vector2), so they are encoded with a tag.
## Decoding restores them so that a loaded EventLog is value-identical to the
## one it was saved from. The only rule for event data payloads: do not use
## the "__vec2i" key for your own data.

const V2I_TAG := "__vec2i"


static func encode_value(value: Variant) -> Variant:
	if value is Vector2i:
		return {V2I_TAG: [value.x, value.y]}
	if value is Array:
		var out: Array = []
		for item in value:
			out.append(encode_value(item))
		return out
	if value is Dictionary:
		var out: Dictionary = {}
		for key in value:
			out[String(key)] = encode_value(value[key])
		return out
	return value


## Godot's JSON parser reads every number as a float, but the rules use
## integers only. A float with an integral value (and safe magnitude) is
## restored to an int so a log round-trip is value-identical.
static func _as_int_if_integral(value: Variant) -> Variant:
	if value is float and abs(value) < 9007199254740992.0 and value == int(value):
		return int(value)
	return value


static func decode_value(value: Variant) -> Variant:
	if value is Dictionary:
		if value.has(V2I_TAG):
			var p: Array = value[V2I_TAG]
			return Vector2i(int(p[0]), int(p[1]))
		var out: Dictionary = {}
		for key in value:
			out[String(key)] = decode_value(value[key])
		return out
	if value is Array:
		var out: Array = []
		for item in value:
			out.append(decode_value(item))
		return out
	return _as_int_if_integral(value)
