class_name SystemCardData
extends RefCounted
## System card kinds (rules §8) and the deck they are drawn from.
##
## Every number for card behavior lives here, not in the behavior scripts.
## The deck is one shared, seeded-shuffled list owned by the engine: each
## player's map layer is explored by drawing from it, so the same square can
## hold different systems on different players' layers (rules §2).


## Cards in the deck. The doc lists the kinds but not the counts, so these
## are designer defaults — tune freely.
const DECK_COUNTS := {
	&"alien_civilization": 3,
	&"habitable_world": 3,
	&"mining_operation": 3,
	&"ancient_gateway": 2,
	&"black_hole": 1,
	&"supernova": 1,
	&"nebula": 1,
	&"asteroid_belt": 1,
	&"colossal_space_battle": 1,
}

## Per-kind numbers (rules §8.1-8.4).
const KIND_CONFIG := {
	&"alien_civilization": {
		## Alive/dead is a weighted roll when the card is drawn.
		"alive_weight": 1,
		"dead_weight": 1,
	},
	&"supernova": {
		## Wealth gained per item in the system when evacuating (§8.4c).
		"evacuation_wealth_per_item": 2,
		## Shields needed to survive the detonation (§8.4c).
		"shields_to_survive_detonation": 3,
	},
	&"asteroid_belt": {
		## The only player who knew about the system: +1 damage;
		## opponents: -1 (§8.4e).
		"attacker_damage_bonus": 1,
		"defender_damage_penalty": 1,
	},
	&"colossal_space_battle": {
		## Each side is joined by these preset ships (§8.4f).
		"pirates_per_side": 1,
		"merchants_per_side": 1,
	},
}


## The deck expanded to one entry per card. Dictionary iteration order is
## insertion order in GDScript, so this list is stable across runs.
static func deck_entries() -> Array[StringName]:
	var out: Array[StringName] = []
	for kind in DECK_COUNTS:
		for i in int(DECK_COUNTS[kind]):
			out.append(StringName(kind))
	return out


static func config_for(kind: StringName) -> Dictionary:
	if KIND_CONFIG.has(kind):
		return KIND_CONFIG[kind]
	return {}
