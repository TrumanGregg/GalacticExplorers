class_name HullData
extends Resource
## One hull type (rules 6.1): capacity, repair cost and the Wealth-upgrade
## note. The upgrade mechanics are implemented in Step 6 (the doc flags an
## [OPEN] overlap between the two upgrade-cost statements); the note is
## data only until then.


@export var id: StringName
@export var display_name: String
@export var hull_space: int
## Wealth cost to repair to full health (1 / 2 / 3).
@export var repair_cost: int
@export_multiline var upgrade_note: String


## Effective capacity under a ruleset config. The gametest overlay doubles
## hull space only — module costs and presets are unchanged (balance doc,
## Section 1, suggested default).
func effective_space(config: GameConfig) -> int:
	if config != null and config.hull_space_doubled:
		return hull_space * 2
	return hull_space
