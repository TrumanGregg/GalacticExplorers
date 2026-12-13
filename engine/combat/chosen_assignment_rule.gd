class_name ChosenAssignmentRule
extends DamageAssignmentRule
## The firer aims (rules 6.3: a torpedo that gets past shields — rules
## 6.6: the fighter — "choose where damage is assigned"). The aim is a
## flat list of {ship_id, module_index, amount} covering one side's
## leaked damage; if it does not sum to the leak, or points at a module
## that is not on the side, it falls back to spreading with a
## push_error (the UI builds legal aims, so this is a safety net).


var choice: Array = []


func _init(chosen: Array) -> void:
	choice = chosen


func assign(ctx: CombatContext, side_index: int, leaked: int) -> Array:
	var total := 0
	for c in choice:
		total += int(c["amount"])
	if total != leaked:
		push_error("ChosenAssignmentRule: aim covers %d of %d leaked damage." % [total, leaked])
		return SpreadAssignmentRule.new().assign(ctx, side_index, leaked)
	for c in choice:
		if not _is_on_side(ctx, side_index, int(c["ship_id"]), int(c["module_index"])):
			push_error("ChosenAssignmentRule: aim targets a module not on side %d." % side_index)
			return SpreadAssignmentRule.new().assign(ctx, side_index, leaked)
	var out: Array = []
	for c in choice:
		if int(c["amount"]) <= 0:
			continue
		out.append({
			"ship_id": int(c["ship_id"]),
			"module_index": int(c["module_index"]),
			"amount": int(c["amount"]),
		})
	return out


func _is_on_side(ctx: CombatContext, side_index: int, ship_id: int, module_index: int) -> bool:
	for ship in ctx.sides[side_index].ships:
		if ship.id == ship_id and module_index < ship.modules.size():
			return true
	return false
