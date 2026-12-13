class_name GameNotOverSpec
extends Spec


func check(ctx: EngineContext, _cmd: Command) -> SpecResult:
	if ctx.state.is_over:
		return SpecResult.fail("The game is already over.")
	return SpecResult.ok()
