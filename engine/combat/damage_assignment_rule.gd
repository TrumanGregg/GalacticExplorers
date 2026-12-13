class_name DamageAssignmentRule
extends RefCounted
## Decides where leaked (post-shield) damage lands (rules 7.2.4: excess
## "must be applied to non-drive systems first"; rules 7.3: damage "can
## be spread among multiple modules"). A swappable policy: return module
## hits as {ship_id, module_index, amount} whose amounts sum to the
## leaked damage.


func assign(_ctx: CombatContext, _side_index: int, _leaked: int) -> Array:
	return []
