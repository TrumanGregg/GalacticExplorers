class_name SpreadAssignmentRule
extends DamageAssignmentRule
## Default: spread the damage one point at a time across non-drive
## modules (ships in list order, modules in list order), and only once
## every non-drive module is fully damaged, across the drives — the
## rules' "non-drive systems first". [Judgment call] the rules allow
## spreading but do not require it; even spreading is the neutral
## default for the simulator. A firer who aims (torpedo / fighter) uses
## ChosenAssignmentRule instead.
##
## A 0-Hull-Point module (Passive Sensors, Gate Drive) has no damage
## capacity by its cost, but is only operable while undamaged (Step 2),
## so one point destroys it: effective capacity 1.
##
## Damage that fits no module (all at capacity) is discarded; the
## ShipDestructionRule decides destruction from total damage anyway.


func assign(ctx: CombatContext, side_index: int, leaked: int) -> Array:
	var non_drives: Array = []
	var drives: Array = []
	for ship in ctx.sides[side_index].ships:
		for i in range(ship.modules.size()):
			var inst: ModuleInstance = ship.modules[i]
			var capacity := inst.data.hull_points
			if capacity == 0:
				capacity = 1
			var target := {
				"ship_id": ship.id,
				"module_index": i,
				"capacity": capacity,
				"used": inst.damage,
				"amount": 0,
			}
			if inst.data.kind == &"drive":
				drives.append(target)
			else:
				non_drives.append(target)
	var left := _spread(non_drives, leaked)
	_spread(drives, left)
	var out: Array = []
	for t in non_drives + drives:
		if int(t["amount"]) > 0:
			out.append({
				"ship_id": t["ship_id"],
				"module_index": int(t["module_index"]),
				"amount": int(t["amount"]),
			})
	return out


func _spread(targets: Array, damage: int) -> int:
	var left := damage
	var progress := true
	while left > 0 and progress:
		progress = false
		for t in targets:
			if left <= 0:
				break
			var space := int(t["capacity"]) - int(t["used"])
			if space <= 0:
				continue
			t["used"] += 1
			t["amount"] += 1
			left -= 1
			progress = true
	return left
