class_name GameConfig
extends Resource
## Ruleset flags for one game — the design-patterns doc's "one configuration
## file next to the numbers". The default lives in
## data/config/default_config.tres; a gametest overlay is a copy of this
## resource with flags toggled, never a code change.


## Gametest (balance doc, Section 1): double hull space only — Destroyer 20,
## Battleship 36, Dreadnought 48 — module costs and presets unchanged.
## Suggested default: off.
@export var hull_space_doubled: bool = false
## [OPEN] (rules 6.5): alien presets reference Shields +13 and the
## Supernova references Shields +3, but neither is in the shield table.
## Suggested default: include both as tiers; their costs sit in the .tres
## files, pending the designer.
@export var extended_shield_tiers: bool = true
