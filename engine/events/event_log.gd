class_name EventLog
extends RefCounted
## The append-only record of every event in a game, plus the RNG seed.
## Seed + log is a complete replay: applying the events through StateReducer
## rebuilds the exact final state.


var seed_value: int
var events: Array[GameEvent] = []


func _init(seed: int = 0) -> void:
	seed_value = seed


func append(ev: GameEvent) -> void:
	events.append(ev)


func save_to_file(path: String) -> Error:
	var payload := {
		"seed": seed_value,
		"events": events.map(func(e: GameEvent) -> Dictionary: return e.to_dict()),
	}
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return OK


static func load_from_file(path: String) -> EventLog:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("EventLog: cannot open '%s' for reading." % path)
		return null
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("EventLog: '%s' is not a valid event log." % path)
		return null
	var log := EventLog.new(int(parsed["seed"]))
	for d in parsed["events"]:
		log.events.append(GameEvent.from_dict(d))
	return log
