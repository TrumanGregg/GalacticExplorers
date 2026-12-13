class_name PlayerNotSetUpSpec
extends Spec


func check(ctx: EngineContext, cmd: Command) -> SpecResult:
	if ctx.state.players.has(cmd.player_id) and ctx.state.players[cmd.player_id].is_set_up:
		return SpecResult.fail("Player %d is already set up." % cmd.player_id)
	return SpecResult.ok()
