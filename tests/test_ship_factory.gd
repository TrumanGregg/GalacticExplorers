extends GutTest
## Step 2: ship composition. The ShipFactory builds legal ships from the
## shared data and rejects illegal ones (over-full hull, two drives,
## duplicate crew) with the exact plain-text reason. Runtime state (damage)
## lives on the ModuleInstances, never on the shared Resources.


var config: GameConfig
var catalog: ModuleCatalog
var factory: ShipFactory


func before_all() -> void:
	config = load("res://data/config/default_config.tres") as GameConfig
	catalog = ModuleCatalog.new()
	catalog.load_base()
	factory = ShipFactory.new(catalog, config)


func test_pirate_ship_builds_exactly_full() -> void:
	# Rules 7.1 pirate preset: Destroyer (10) = Torpedo 4 + Shields +6 (2) + Warp 4.
	var ship := factory.build(0, &"destroyer", [&"torpedo", &"shields_plus_6", &"warp_drive"], Vector2i(3, 3))
	assert_not_null(ship, "pirate preset fits a Destroyer exactly")
	assert_eq(ship.hull_points_used(), 10)
	assert_eq(ship.free_hull_space(config), 0)
	assert_eq(ship.instances_of_kind(&"weapon").size(), 1)
	assert_eq(ship.instances_of_kind(&"drive").size(), 1)
	assert_eq(ship.instances_of_kind(&"shield").size(), 1)


func test_merchant_ship_builds_exactly_full() -> void:
	# Rules 7.1 merchant preset: Battleship (18) = Laser 2 + Warp 4 + 3x Cargo 12.
	var ship := factory.build(1, &"battleship", [&"laser", &"warp_drive", &"cargo", &"cargo", &"cargo"], Vector2i(1, 1))
	assert_not_null(ship, "merchant preset fits a Battleship exactly")
	assert_eq(ship.hull_points_used(), 18)
	assert_eq(ship.free_hull_space(config), 0)


func test_zero_cost_gate_drive_frees_hull_space() -> void:
	var ship := factory.build(0, &"dreadnought", [&"railgun", &"railgun", &"laser", &"laser", &"shields_plus_26", &"active_sensors", &"gate_drive"], Vector2i(2, 2))
	assert_not_null(ship)
	assert_eq(ship.hull_points_used(), 22)
	assert_eq(ship.free_hull_space(config), 2, "the 0-cost Gate Drive costs nothing")


func test_over_full_hull_is_rejected_with_reason() -> void:
	var proposal := factory.proposal_from_ids(&"destroyer", [&"torpedo", &"torpedo", &"warp_drive"])
	var r := factory.validate(proposal)
	assert_false(r.is_ok, "12 of 10 Hull Space is rejected")
	assert_eq(r.reason, "Not enough Hull Space: the build uses 12 of 10.")


func test_two_drives_are_rejected_with_reason() -> void:
	var proposal := factory.proposal_from_ids(&"destroyer", [&"warp_drive", &"gate_drive"])
	var r := factory.validate(proposal)
	assert_false(r.is_ok, "Warp + Gate is two drives")
	assert_eq(r.reason, "Only one drive can be equipped (the build has 2).")


func test_duplicate_crew_is_rejected_with_reason() -> void:
	var proposal := factory.proposal_from_ids(&"dreadnought", [&"ace_pilot", &"ace_pilot", &"warp_drive"])
	var r := factory.validate(proposal)
	assert_false(r.is_ok, "two Ace Pilots is duplicate crew")
	assert_eq(r.reason, "Duplicate crew: only one Ace Pilot per ship.")


func test_distinct_crew_types_are_allowed() -> void:
	var ship := factory.build(0, &"dreadnought", [&"ace_pilot", &"wealthy_merchant", &"warp_drive"], Vector2i(0, 0))
	assert_not_null(ship, "different crew types may coexist")


func test_befriended_alien_and_a_variant_are_distinct_types() -> void:
	# Rules 6.6 is "one of each type": the base alien and a variant are
	# different module types, so both may be aboard.
	var ship := factory.build(0, &"battleship", [&"befriended_alien", &"befriended_fallen", &"warp_drive"], Vector2i(0, 0))
	assert_not_null(ship)


func test_unknown_ids_give_null_and_push_error() -> void:
	var ship := factory.build(0, &"galactica", [&"torpedo"], Vector2i(0, 0))
	assert_null(ship)
	assert_push_error("unknown hull or module id", "unknown hull id is reported")
	var ship2 := factory.build(0, &"destroyer", [&"phlebotomizer"], Vector2i(0, 0))
	assert_null(ship2)
	assert_push_error("unknown hull or module id", "unknown module id is reported")


func test_illegal_build_from_ids_is_null_with_the_reason() -> void:
	var ship := factory.build(0, &"destroyer", [&"warp_drive", &"gate_drive"], Vector2i(0, 0))
	assert_null(ship)
	assert_push_error("build rejected: Only one drive can be equipped (the build has 2).")


func test_hull_space_doubled_allows_builds_that_base_rejects() -> void:
	# Balance doc Section 1: a config overlay (a duplicate with the flag on),
	# not a code path. Destroyer 10 -> 20; module costs unchanged.
	var overlay := config.duplicate() as GameConfig
	overlay.hull_space_doubled = true
	var doubled := ShipFactory.new(catalog, overlay)
	var ids: Array[StringName] = [&"torpedo", &"torpedo", &"warp_drive"]
	var r_base := factory.validate(factory.proposal_from_ids(&"destroyer", ids))
	assert_false(r_base.is_ok, "12 of 10 is illegal on the base rules")
	var ship := doubled.build(0, &"destroyer", ids, Vector2i(0, 0))
	assert_not_null(ship, "the same 12 points is legal on the doubled Destroyer (20)")
	assert_eq(ship.free_hull_space(overlay), 8)


func test_doubled_capacity_is_20_not_infinite() -> void:
	var overlay := config.duplicate() as GameConfig
	overlay.hull_space_doubled = true
	var doubled := ShipFactory.new(catalog, overlay)
	var ids: Array[StringName] = [&"railgun", &"torpedo", &"laser", &"shields_plus_26", &"warp_drive"]
	var r := doubled.validate(doubled.proposal_from_ids(&"destroyer", ids))
	assert_false(r.is_ok, "22 points still does not fit a doubled Destroyer")
	assert_eq(r.reason, "Not enough Hull Space: the build uses 22 of 20.")


func test_damage_lives_on_the_instance_not_the_data() -> void:
	var a := factory.build(0, &"destroyer", [&"torpedo", &"shields_plus_6", &"warp_drive"], Vector2i(1, 1))
	var b := factory.build(1, &"destroyer", [&"torpedo", &"shields_plus_6", &"warp_drive"], Vector2i(2, 2))
	var torp_a: ModuleInstance = a.instances_of_kind(&"weapon")[0]
	torp_a.damage = 4
	assert_false(torp_a.is_operable(), "damage >= Hull Points (4) makes the torpedo inoperable")
	var torp_b: ModuleInstance = b.instances_of_kind(&"weapon")[0]
	assert_true(torp_b.is_operable(), "the other ship's same-type module is unaffected")
	assert_eq(catalog.get_module(&"torpedo").hull_points, 4, "the shared Resource was never written")


func test_operable_boundaries() -> void:
	var laser := ModuleInstance.new(catalog.get_module(&"laser"))
	assert_true(laser.is_operable(), "fresh laser operable")
	laser.damage = 1
	assert_true(laser.is_operable(), "1 < 2: laser still fires")
	laser.damage = 2
	assert_false(laser.is_operable(), "2 >= 2: laser damaged")
	var passive := ModuleInstance.new(catalog.get_module(&"passive_sensors"))
	assert_true(passive.is_operable(), "0-point module operable while undamaged")
	passive.damage = 1
	assert_false(passive.is_operable(), "0-point module inoperable once damaged")
