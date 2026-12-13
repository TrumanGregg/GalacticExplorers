extends GutTest
## Step 2: the data files themselves. Rules doc Section 6 is the source of
## truth; this suite pins every number so a stray edit of a .tres is caught,
## and checks the gametest overlay and the [OPEN] flag defaults.


var config: GameConfig
var catalog: ModuleCatalog


func before_all() -> void:
	config = load("res://data/config/default_config.tres") as GameConfig
	catalog = ModuleCatalog.new()
	catalog.load_base()


func test_default_config_flags() -> void:
	assert_false(config.hull_space_doubled, "gametest overlay is off by default")
	assert_true(config.extended_shield_tiers, "[OPEN] shield tiers are included by the suggested default (rules 6.5)")


func test_catalog_loads_every_file() -> void:
	assert_eq(catalog.hulls.size(), 3, "three hull types")
	assert_eq(catalog.modules.size(), 27, "27 module types")
	assert_eq(catalog.modules_of_kind(&"drive").size(), 3)
	assert_eq(catalog.modules_of_kind(&"weapon").size(), 4)
	assert_eq(catalog.modules_of_kind(&"storage").size(), 2)
	assert_eq(catalog.modules_of_kind(&"shield").size(), 4)
	assert_eq(catalog.modules_of_kind(&"crew").size(), 12)
	assert_eq(catalog.modules_of_kind(&"sensor").size(), 2)


func test_hull_numbers_match_rules_6_1() -> void:
	assert_eq(catalog.get_hull(&"destroyer").hull_space, 10)
	assert_eq(catalog.get_hull(&"destroyer").repair_cost, 1)
	assert_eq(catalog.get_hull(&"battleship").hull_space, 18)
	assert_eq(catalog.get_hull(&"battleship").repair_cost, 2)
	assert_eq(catalog.get_hull(&"dreadnought").hull_space, 24)
	assert_eq(catalog.get_hull(&"dreadnought").repair_cost, 3)
	assert_eq(
		catalog.get_hull(&"destroyer").upgrade_note,
		"May be upgraded via Wealth to gain one extra movement after using FTL movement."
	)


func test_module_costs_match_rules_6() -> void:
	# Rules 6.2-6.7: "Cost" means the Hull Points a module uses.
	var cases: Array = [
		[&"warp_drive", 4], [&"gate_drive", 0], [&"ancient_gatecrasher_drive", 0],
		[&"torpedo", 4], [&"laser", 2], [&"railgun", 4], [&"nano_swarm", 4],
		[&"cargo", 4], [&"colonist", 4],
		[&"shields_plus_6", 2], [&"shields_plus_26", 8],
		[&"distinguished_diplomat", 2], [&"ace_pilot", 2], [&"veteran_warrior", 2],
		[&"wealthy_merchant", 2], [&"pirate_captain", 2], [&"maverick_archeologist", 2],
		[&"befriended_alien", 2], [&"befriended_fallen", 2], [&"befriended_devolved", 2],
		[&"befriended_aggressive", 2], [&"befriended_peaceful", 2], [&"befriended_technological", 2],
		[&"active_sensors", 2], [&"passive_sensors", 0],
	]
	for row in cases:
		var mid: StringName = row[0]
		var expected: int = row[1]
		assert_eq(catalog.get_module(mid).hull_points, expected, "rules cost of %s" % String(mid))


func test_extended_shield_tiers_are_pending_the_designer() -> void:
	# [OPEN] rules 6.5: +3/+13 are the suggested default tiers; the doc says
	# their costs are "to be set by the designer", so these values are data,
	# not law, and the gate flag must work both ways.
	assert_eq(catalog.get_module(&"shields_plus_3").hull_points, 1)
	assert_eq(catalog.get_module(&"shields_plus_13").hull_points, 4)
	assert_eq(catalog.available_modules(config).size(), 27, "default config exposes all tiers")
	var strict := config.duplicate() as GameConfig
	strict.extended_shield_tiers = false
	var out := catalog.available_modules(strict)
	assert_eq(out.size(), 25, "flag off -> the +3/+13 tiers are unavailable")
	for m in out:
		assert_ne(m.id, &"shields_plus_3")
		assert_ne(m.id, &"shields_plus_13")


func test_shield_and_sensor_numbers() -> void:
	assert_eq(catalog.get_module(&"shields_plus_3").shield_points, 3)
	assert_eq(catalog.get_module(&"shields_plus_6").shield_points, 6)
	assert_eq(catalog.get_module(&"shields_plus_13").shield_points, 13)
	assert_eq(catalog.get_module(&"shields_plus_26").shield_points, 26)
	assert_eq(catalog.get_module(&"active_sensors").sensor_range, 2, "Active: this system + adjacent")
	assert_eq(catalog.get_module(&"passive_sensors").sensor_range, 1, "Passive: this system only")
	assert_eq(catalog.get_module(&"laser").sensor_range, 0, "non-sensors have no range")
