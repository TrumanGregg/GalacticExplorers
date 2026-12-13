extends GutTest
## EventLog: seed + events must survive a file round-trip (replay source).

const PATH := "user://gut_event_log_test.json"


func test_save_and_load_roundtrip() -> void:
	var log := EventLog.new(777)
	log.append(GameEvent.new(&"wealth_gained").with_data({"player_id": 0, "amount": 5}))
	log.append(GameEvent.new(&"ship_moved").with_data({
		"ship_id": 1,
		"to": Vector2i(1, 1),
	}).with_audience([2]))
	assert_eq(log.save_to_file(PATH), OK, "save succeeds")

	var loaded := EventLog.load_from_file(PATH)
	assert_not_null(loaded, "load succeeds")
	assert_eq(loaded.seed_value, 777, "seed survives")
	assert_eq(loaded.events.size(), 2, "event count survives")
	assert_eq(loaded.events[0].type, &"wealth_gained")
	assert_eq(loaded.events[0].data["amount"], 5)
	assert_eq(loaded.events[1].data["to"], Vector2i(1, 1), "Vector2i survives the file round-trip")
	assert_eq(loaded.events[1].audience.size(), 1)
	assert_eq(loaded.events[1].audience[0], 2)


func test_load_missing_file_returns_null() -> void:
	var loaded := EventLog.load_from_file("user://gut_does_not_exist_%d.json" % Time.get_ticks_msec())
	assert_null(loaded)
	assert_push_error("cannot open", "missing file is reported")
