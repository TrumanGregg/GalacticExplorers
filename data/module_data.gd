class_name ModuleData
extends Resource
## One type of ship module (rules 6.2-6.7). A shared read-only Resource:
## every ship holds ModuleInstances pointing at it, and the instances own
## all runtime state (damage, cargo). This Resource is never mutated.
##
## `hull_points` is the "Cost" of the rules tables: the Hull Space the
## module occupies.


@export var id: StringName
@export var display_name: String
@export_multiline var description: String
## One of &"drive", &"weapon", &"storage", &"shield", &"crew", &"sensor".
@export var kind: StringName = &"weapon"
@export var hull_points: int
## Rule hook: which behavior script handles this module in combat,
## movement or pinging ("" = no behavior yet).
@export var behavior_id: StringName
## [OPEN] data-inclusion gate: name of the GameConfig flag that must be
## true for this module to be usable ("" = always available).
@export var config_flag: StringName = &""
## Per-kind numbers (0 = not applicable):
@export var shield_points: int = 0
## Sensor range: 0 = not a sensor, 1 = this system, 2 = + adjacent.
@export var sensor_range: int = 0


func is_available(config: GameConfig) -> bool:
	if config_flag == &"":
		return true
	return bool(config.get(config_flag))
