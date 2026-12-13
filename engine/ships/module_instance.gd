class_name ModuleInstance
extends RefCounted
## One equipped copy of a module type: the shared read-only ModuleData plus
## this ship's runtime state for it (damage, cargo carried, detachments).
## A Ship holds instances; instances never write back to the shared
## Resource, so two ships with the same module type stay independent.


var data: ModuleData
var damage: int = 0
## Cargo carried (Cargo modules hold at most one each).
var cargo: int = 0
## Colonial Detachments carried (Colonist modules, one each).
var detachments: int = 0


func _init(module_data: ModuleData) -> void:
	data = module_data


## Damaged modules are inoperable (rules 7.3): damage >= Hull Points.
## 0-Hull-Point modules (e.g. Passive Sensors) carry no damage capacity, so
## they are operable only while undamaged.
func is_operable() -> bool:
	if data.hull_points == 0:
		return damage == 0
	return damage < data.hull_points


## Would the module be damaged at the given TOTAL damage? A pure check
## for the combat ledger, which computes post-combat damage without
## mutating instances during resolve(). Same threshold as is_operable().
func is_damaged_now(damage_value: int) -> bool:
	if data.hull_points == 0:
		return damage_value >= 1
	return damage_value >= data.hull_points
