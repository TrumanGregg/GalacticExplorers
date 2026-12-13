class_name EffectCollector
extends RefCounted
## Gathers every active combat modifier for one combat (design doc 4.6):
## the crew modules aboard each side's ships, plus per-side extras that
## later phases plug in without touching the pipeline (Phase 4 system
## cards such as the Asteroid Belt, alien technologies such as Adamantium
## Armor, civilization abilities).
##
## Module modifiers are only active while the module is operable (rules
## 7.3: "Crew Member effects do not work" when damaged).


var sides: Array[CombatSide]
var _side_modifiers: Array = []  # per side: Array[CombatModifier]


func _init(combat_sides: Array[CombatSide]) -> void:
	sides = combat_sides
	for s in combat_sides:
		_side_modifiers.append([])


## Non-module modifiers for one side (a system card, a tech, a civ
## ability). Call before the pipeline runs.
func add_modifiers(side_index: int, mods: Array[CombatModifier]) -> void:
	_side_modifiers[side_index].append_array(mods)


## Scans both sides' operable modules for combat effects. Module order is
## deterministic (side's ships in list order, modules in list order).
func collect() -> void:
	for side_index in range(sides.size()):
		var mods: Array = _side_modifiers[side_index]
		for ship in sides[side_index].ships:
			for inst in ship.modules:
				if not inst.is_operable():
					continue
				var mod := ModuleModifiers.for_module(inst.data.behavior_id)
				if mod != null:
					mods.append(mod)


## base + all additions, then all multipliers, in collection order.
func query(side_index: int, query_id: StringName, base: int, ctx: CombatContext) -> int:
	var value := base
	var mods: Array = _side_modifiers[side_index]
	for m in mods:
		value += m.add_delta(query_id, ctx)
	for m in mods:
		value = m.multiply(value, query_id, ctx)
	return value
