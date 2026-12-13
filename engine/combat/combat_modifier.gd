class_name CombatModifier
extends RefCounted
## One effect that adjusts a combat number (design doc 4.6): crew modules,
## alien technologies, civilization abilities, system cards and missions
## all plug in here. The EffectCollector gathers the active modifiers per
## side, so the rules code never asks "which crew is aboard?".
##
## Order of application is explicit (design doc 4.6): all additions first,
## then multipliers, so values stay predictable.

## Plain text for logs / UI ("Befriended Fallen: +1 projectile damage").
var label: String = ""


func add_delta(_query: StringName, _ctx: CombatContext) -> int:
	return 0


func multiply(_value: int, _query: StringName, _ctx: CombatContext) -> int:
	return _value
