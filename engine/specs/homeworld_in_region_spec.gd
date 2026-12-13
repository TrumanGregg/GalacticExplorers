class_name HomeworldInRegionSpec
extends Spec
## Rules §2 / §10: the homeworld must be a square on the map, and one of the
## 5 squares of the player's starting region for the chosen civilization.


func check(_ctx: EngineContext, cmd: Command) -> SpecResult:
	if not (cmd is SetupCommand):
		return SpecResult.ok()
	var cmd2: SetupCommand = cmd
	var id := MapData.square_id(cmd2.homeworld_square)
	if id == "":
		return SpecResult.fail("Homeworld position %s is not on the map." % str(cmd2.homeworld_square))
	if not MapData.starting_region(cmd2.civ).has(id):
		return SpecResult.fail("Square %s is not in the %s starting region." % [id, String(cmd2.civ)])
	return SpecResult.ok()
