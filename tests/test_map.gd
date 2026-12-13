extends GutTest
## Step 4a (rules §2): map geometry, the [OPEN] adjacency policies, the
## starting regions, and HomeworldInRegionSpec (setup validation).


func _ctx() -> EngineContext:
	var ctx := EngineContext.new()
	ctx.rng = GameRng.new(1)
	ctx.state = GameState.new()
	ctx.event_log = EventLog.new(1)
	ctx.bus = EventBus.new()
	return ctx


func test_map_has_13_unique_squares_and_matching_lookup_tables() -> void:
	assert_eq(MapData.SQUARES.size(), 13)
	assert_eq(MapData.all_square_ids().size(), 13)
	var seen: Dictionary = {}
	for id in MapData.SQUARES:
		var pos: Vector2i = MapData.SQUARES[id]
		assert_true(pos.x >= 0 and pos.x <= 4 and pos.y >= 0 and pos.y <= 4, "square %s in bounds" % id)
		assert_false(seen.has(pos), "position of %s is unique" % id)
		seen[pos] = id
		# Both lookup tables agree in both directions.
		assert_eq(MapData.square_id(MapData.SQUARES[id]), id)
		assert_eq(MapData.position(id), MapData.SQUARES[id])


func test_off_map_positions_are_rejected() -> void:
	assert_false(MapData.is_square(Vector2i(0, 0)), "(0,0) is not a square")
	assert_eq(MapData.square_id(Vector2i(0, 0)), "")
	assert_true(MapData.is_square(Vector2i(2, 2)))
	assert_eq(MapData.square_id(Vector2i(2, 2)), "C3", "the center square is C3")
	assert_eq(MapData.position("Z9"), Vector2i(-1, -1))
	assert_push_error("not a square on the map", "unknown id is reported")


func test_unknown_civ_has_no_region() -> void:
	var none: Array[String] = MapData.starting_region(&"no_such_civ")
	assert_eq(none.size(), 0)


func test_orthogonal_adjacency_is_the_default_rule() -> void:
	var rule := OrthogonalAdjacencyRule.new()
	# The center has exactly the four orthogonal neighbors.
	assert_eq(rule.neighbors("C3"), ["B3", "C2", "C4", "D3"])
	# Edge and corner squares have fewer.
	assert_eq(rule.neighbors("C1"), ["C2"])
	assert_eq(rule.neighbors("A3"), ["B3"])
	assert_eq(rule.neighbors("E3"), ["D3"])
	# Diagonals do NOT count (the doc's current rule).
	assert_false(rule.is_adjacent("B2", "C3"))
	assert_false(rule.is_adjacent("C3", "B2"), "symmetric")


func test_diagonal_rule_is_the_open_alternative() -> void:
	var rule := DiagonalAdjacencyRule.new()
	assert_true(rule.is_adjacent("B2", "C3"), "diagonals count as adjacent")
	assert_eq(rule.neighbors("C3").size(), 8, "center gets eight-way neighbors")
	assert_eq(rule.neighbors("A3"), ["B2", "B3", "B4"], "edge squares stay within the map")
	assert_true(rule.is_adjacent("C1", "C2"), "orthogonal adjacency still holds")


func test_starting_regions_match_the_rules_document() -> void:
	# The exact table from rules §2 (restated in §10).
	assert_eq(MapData.starting_region(&"draenor"), ["C1", "B2", "C2", "D2", "C3"])
	assert_eq(MapData.starting_region(&"necrontyr"), ["D2", "C3", "D3", "E3", "D4"])
	assert_eq(MapData.starting_region(&"terra"), ["C3", "B4", "C4", "D4", "C5"])
	assert_eq(MapData.starting_region(&"krypton"), ["B2", "A3", "B3", "C3", "B4"])
	# The doc's membership claims: C3 belongs to all four regions; B2, D2,
	# B4 and D4 each belong to two. (Note: the doc's "plus shape" is loose —
	# two squares per region sit diagonal to the arm, so under the current
	# orthogonal-only default rule they are isolated vertices. A region only
	# constrains homeworld placement, so that is harmless.)
	var memberships: Dictionary = {}
	for civ in ["draenor", "necrontyr", "terra", "krypton"]:
		var region: Array[String] = MapData.starting_region(StringName(civ))
		assert_eq(region.size(), 5, "%s has five squares" % civ)
		for sq in region:
			assert_true(MapData.is_square(MapData.position(sq)), "%s: %s is on the map" % [civ, sq])
			memberships[sq] = int(memberships.get(sq, 0)) + 1
	assert_eq(int(memberships["C3"]), 4, "the center belongs to every region")
	for sq in ["B2", "D2", "B4", "D4"]:
		assert_eq(int(memberships[sq]), 2, "%s belongs to two regions" % sq)
	for sq in ["C1", "C2", "D3", "E3", "B3", "A3", "C4", "C5"]:
		assert_eq(int(memberships[sq]), 1, "%s belongs to one region" % sq)


func test_homeworld_in_region_spec() -> void:
	var ctx := _ctx()
	var spec := HomeworldInRegionSpec.new()
	var ok_res := spec.check(ctx, SetupCommand.new(0, &"terra", Vector2i(2, 2)))
	assert_true(ok_res.is_ok, "C3 belongs to every region")
	var off_map := spec.check(ctx, SetupCommand.new(0, &"terra", Vector2i(0, 0)))
	assert_false(off_map.is_ok, "off-map square rejected")
	var wrong_region := spec.check(ctx, SetupCommand.new(0, &"krypton", Vector2i(2, 4)))
	assert_false(wrong_region.is_ok, "C5 is not in krypton's region")
	var unknown_civ := spec.check(ctx, SetupCommand.new(0, &"nope", Vector2i(2, 2)))
	assert_false(unknown_civ.is_ok, "unknown civ has no region")
	var other_cmd := spec.check(ctx, PassCommand.new(0))
	assert_true(other_cmd.is_ok, "non-setup commands are not constrained by this spec")
