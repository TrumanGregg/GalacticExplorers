class_name SetupPhase
extends Phase
## Pre-round setup: every player secretly picks a civilization and a
## homeworld square (rules doc default: chosen secretly and simultaneously;
## the ship starts on the homeworld).
##
## NOTE: the player_set_up event currently carries the civ privately along
## with the square. Civilization choice is public in the rules, so when the
## civ data lands in Step 7 this is split into a public civ event and a
## private homeworld event.


func _init() -> void:
	super(&"setup")


func accept(state: GameState, cmd: Command) -> SpecResult:
	if not (cmd is SetupCommand):
		return SpecResult.fail("Setup only accepts SetupCommand.")
	var result := AllOf.new([
		GameNotOverSpec.new(),
		PlayerExistsSpec.new(),
		PlayerNotSetUpSpec.new(),
	]).check(_ctx, cmd)
	if not result.is_ok:
		return result
	_pending[cmd.player_id] = cmd
	return result


func resolve(state: GameState, _ctx: EngineContext) -> Array[GameEvent]:
	var events: Array[GameEvent] = []
	for pid in pending_player_ids():
		var cmd: SetupCommand = _pending[pid]
		events.append(
			GameEvent.new(&"player_set_up")
			.with_data({
				"player_id": pid,
				"civ": cmd.civ,
				"square": cmd.homeworld_square,
			})
			.with_audience([pid])
		)
	events.append(
		GameEvent.new(&"setup_complete")
		.with_data({"player_count": state.active_player_ids().size()})
	)
	return events
