class_name MandatoryCombatRule
extends RefCounted
## [OPEN] Mandatory vs optional combat (design doc's MandatoryCombatRule).
## Default from the rules doc (Section 4 / 7.1): Pirates are mandatory —
## "they attack you" — and every other enemy (Merchants, Aliens,
## ground-to-space weapons, faction fleets) is optional unless a rule
## forces it.
##
## One carve-out (rules 6.6, Pirate Captain): "Pirates do not attack
## you, so combat against them is not mandatory" — an operable Pirate
## Captain aboard the player's ship makes Pirate combat optional.
##
## A Specification the combat trigger (Phase 4) asks before creating a
## combat. Swappable: a "all enemy ships are mandatory" variant is a
## different class.


static func is_mandatory(player_ships: Array[Ship], enemy_ships: Array[Ship]) -> bool:
	if not _has_ship_kind(enemy_ships, &"pirate"):
		return false
	return not _has_operable_module(player_ships, &"pirate_captain")


static func _has_ship_kind(ships: Array[Ship], kind: StringName) -> bool:
	for s in ships:
		if s.ship_kind == kind:
			return true
	return false


static func _has_operable_module(ships: Array[Ship], module_id: StringName) -> bool:
	for s in ships:
		for m in s.modules:
			if m.data.id == module_id and m.is_operable():
				return true
	return false
