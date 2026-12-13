class_name ModuleCatalog
extends RefCounted
## Loads the shared hull and module Resources under data/ once and hands
## them out by id. Ships and the ShipFactory share these Resources and
## never mutate them (runtime state lives on Ship / ModuleInstance).
##
## When the designer adds a module, add its .tres path below.


const HULL_FILES: Array[String] = [
	"res://data/hulls/destroyer.tres",
	"res://data/hulls/battleship.tres",
	"res://data/hulls/dreadnought.tres",
]
const MODULE_FILES: Array[String] = [
	# Drives (6.2)
	"res://data/modules/warp_drive.tres",
	"res://data/modules/gate_drive.tres",
	"res://data/modules/ancient_gatecrasher_drive.tres",
	# Weapons (6.3)
	"res://data/modules/torpedo.tres",
	"res://data/modules/laser.tres",
	"res://data/modules/railgun.tres",
	"res://data/modules/nano_swarm.tres",
	# Storage (6.4)
	"res://data/modules/cargo.tres",
	"res://data/modules/colonist.tres",
	# Shields (6.5, +3/+13 are the [OPEN] extended tiers)
	"res://data/modules/shields_plus_3.tres",
	"res://data/modules/shields_plus_6.tres",
	"res://data/modules/shields_plus_13.tres",
	"res://data/modules/shields_plus_26.tres",
	# Crew (6.6)
	"res://data/modules/distinguished_diplomat.tres",
	"res://data/modules/ace_pilot.tres",
	"res://data/modules/veteran_warrior.tres",
	"res://data/modules/wealthy_merchant.tres",
	"res://data/modules/pirate_captain.tres",
	"res://data/modules/maverick_archeologist.tres",
	"res://data/modules/befriended_alien.tres",
	"res://data/modules/befriended_fallen.tres",
	"res://data/modules/befriended_devolved.tres",
	"res://data/modules/befriended_aggressive.tres",
	"res://data/modules/befriended_peaceful.tres",
	"res://data/modules/befriended_technological.tres",
	# Sensors (6.7)
	"res://data/modules/active_sensors.tres",
	"res://data/modules/passive_sensors.tres",
]

var hulls: Array[HullData] = []
var modules: Array[ModuleData] = []
var _hulls_by_id: Dictionary = {}
var _modules_by_id: Dictionary = {}


func load_base() -> void:
	for path in HULL_FILES:
		var h := load(path) as HullData
		assert(h != null, "ModuleCatalog: failed to load %s" % path)
		hulls.append(h)
		_hulls_by_id[h.id] = h
	for path in MODULE_FILES:
		var m := load(path) as ModuleData
		assert(m != null, "ModuleCatalog: failed to load %s" % path)
		modules.append(m)
		_modules_by_id[m.id] = m


func get_hull(hull_id: StringName) -> HullData:
	return _hulls_by_id.get(hull_id)


func get_module(module_id: StringName) -> ModuleData:
	return _modules_by_id.get(module_id)


## All loaded modules of a kind, in data order.
func modules_of_kind(kind: StringName) -> Array[ModuleData]:
	var out: Array[ModuleData] = []
	for m in modules:
		if m.kind == kind:
			out.append(m)
	return out


## What a player may actually use under this config (the [OPEN]
## data-inclusion flags are applied here).
func available_modules(config: GameConfig) -> Array[ModuleData]:
	var out: Array[ModuleData] = []
	for m in modules:
		if m.is_available(config):
			out.append(m)
	return out
