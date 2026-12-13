class_name ModuleModifiers
extends RefCounted
## The combat numbers crew modules provide (rules 6.6). One entry per
## effect; a new crew ability adds a line here (or a richer
## CombatModifier subclass when it needs context).


## A plain "+delta to this query" modifier.
class Addition extends CombatModifier:
	var query: StringName
	var delta: int

	func add_delta(q: StringName, _ctx: CombatContext) -> int:
		if q == query:
			return delta
		return 0


static func for_module(behavior_id: StringName) -> CombatModifier:
	match behavior_id:
		# 6.6 Befriended Fallen: "your projectile weapons deal 1 extra damage."
		&"befriended_fallen":
			return _add(&"projectile_damage", 1, "Befriended Fallen: +1 projectile damage")
		# 6.6 Befriended Aggressive: "Torpedoes fire again on a roll of 6 or more."
		&"befriended_aggressive":
			return _add(&"torpedo_refire", 1, "Befriended Aggressive: torpedoes re-fire on a 6")
		# 6.6 Wealthy Merchant: "Gain 1 additional Wealth whenever you sell any Cargo."
		# (Spent by the economy in Phase 6; collected here so the hook exists.)
		&"wealthy_merchant":
			return _add(&"wealth_from_cargo_sale", 1, "Wealthy Merchant: +1 Wealth per Cargo sold")
	return null


static func _add(query_id: StringName, delta: int, label: String) -> Addition:
	var m := Addition.new()
	m.query = query_id
	m.delta = delta
	m.label = label
	return m
