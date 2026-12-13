class_name ShipPresets
extends RefCounted
## The fixed enemy fleet compositions (rules 7.1: "Pirate ship:
## Destroyer, 10 Hull Space: 1 Torpedo, 1 Shields +6, 1 Warp Drive" /
## "Merchant ship: Battleship, 18 Hull Space: 1 Laser, 1 Warp Drive,
## 3 Cargo"). Both loadouts fill their hull exactly — the data was
## checked against the Step 2 build specs when this was written.
##
## Spawning (where and when they appear) is Phase 4's SpawnRule; this
## only builds the ships. Preset ships have owner_id -1 and ship_kind
## "pirate"/"merchant", which MandatoryCombatRule and the bounty rule
## (Phase 5) key off.


const PIRATE_HULL := &"destroyer"
const PIRATE_MODULES: Array[StringName] = [&"torpedo", &"shields_plus_6", &"warp_drive"]
const MERCHANT_HULL := &"battleship"
const MERCHANT_MODULES: Array[StringName] = [&"laser", &"warp_drive", &"cargo", &"cargo", &"cargo"]


## Builds a Pirate ship (null + push_error if the data is inconsistent).
static func pirate(factory: ShipFactory, at: Vector2i) -> Ship:
	return _build(factory, PIRATE_HULL, PIRATE_MODULES, &"pirate", at)


## Builds a Merchant ship (null + push_error if the data is inconsistent).
static func merchant(factory: ShipFactory, at: Vector2i) -> Ship:
	return _build(factory, MERCHANT_HULL, MERCHANT_MODULES, &"merchant", at)


static func _build(
	factory: ShipFactory, hull_id: StringName, module_ids: Array[StringName],
	kind: StringName, at: Vector2i) -> Ship:
	var ship := factory.build(-1, hull_id, module_ids, at)
	if ship != null:
		ship.ship_kind = kind
	return ship
