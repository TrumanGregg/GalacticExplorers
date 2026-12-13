class_name PlayerExistsSpec
extends Spec


func check(ctx: EngineContext, cmd: Command) -> SpecResult:
	if not ctx.state.players.has(cmd.player_id):
		return SpecResult.fail("Unknown player %d." % cmd.player_id)
	return SpecResult.ok()
