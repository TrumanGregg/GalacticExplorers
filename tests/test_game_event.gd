extends GutTest
## GameEvent: serialization round-trips and audience visibility.


func test_to_dict_from_dict_roundtrip_preserves_vector2i() -> void:
	var ev := GameEvent.new(&"ship_moved").with_data({
		"ship_id": 1,
		"to": Vector2i(2, 3),
	})
	ev.seq = 5
	ev.audience = [1, 2]
	var decoded := GameEvent.from_dict(ev.to_dict())
	assert_eq(decoded.seq, 5, "seq survives round-trip")
	assert_eq(decoded.type, &"ship_moved", "type survives round-trip")
	assert_eq(decoded.data["ship_id"], 1, "data value survives round-trip")
	assert_eq(decoded.data["to"], Vector2i(2, 3), "Vector2i survives round-trip")
	assert_eq(decoded.audience.size(), 2, "audience size survives round-trip")
	assert_eq(decoded.audience[0], 1, "audience[0] survives round-trip")
	assert_eq(decoded.audience[1], 2, "audience[1] survives round-trip")


func test_json_roundtrip_keeps_events_intact() -> void:
	var ev := GameEvent.new(&"ship_moved").with_data({
		"ship_id": 1,
		"to": Vector2i(1, 1),
	})
	ev.audience = [2]
	var text := JSON.stringify(ev.to_dict())
	var reparsed: Variant = JSON.parse_string(text)
	var decoded := GameEvent.from_dict(reparsed)
	assert_eq(decoded.data["to"], Vector2i(1, 1), "Vector2i survives a real JSON round-trip")
	assert_eq(decoded.audience[0], 2, "audience survives a real JSON round-trip")


func test_is_visible_to_audience() -> void:
	var everyone := GameEvent.new(&"broadcast")
	var only_one := GameEvent.new(&"reveal").with_audience([1])
	assert_true(everyone.is_visible_to(3), "empty audience is visible to everyone")
	assert_true(only_one.is_visible_to(1), "listed player sees the event")
	assert_false(only_one.is_visible_to(2), "other players do not see a private event")
