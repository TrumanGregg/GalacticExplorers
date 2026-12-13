class_name SetupPhase
extends Phase
## Pre-round setup: every player secretly picks a civilization and a
## homeworld square (rules doc default: chosen secretly and simultaneously;
## the ship starts on the homeworld).
##
## The homeworld square is explored on the player's own map layer at setup
## (rules §2): a homeworld card, not a deck draw. Civ choice is public
## (civ_chosen); the square stays private (player_set_up, audience = the
## player).


func _init() -> void:
	super(&"setup")


func accept(state: GameState, cmd: Command) -> SpecResult:
	if not (cmd is SetupCommand):
		return SpecResult.fail("Setup only accepts SetupCommand.")
	var result := AllOf.new([
		GameNotOverSpec.new(),
		PlayerExistsSpec.new(),
		PlayerNotSetUpSpec.new(),
		HomeworldInRegionSpec.new(),
	]).check(_ctx, cmd)
	if not result.is_ok:
		return result
	_pending[cmd.player_id] = cmd
	return result


func resolve(state: GameState, _ctx: EngineContext) -> Array[GameEvent]:
	var events: Array[GameEvent] = []
	for pid in pending_player_ids():
		var cmd: SetupCommand = _pending[pid]
		# Civ choice is public (rules §10); the homeworld square stays
		# private (rules doc suggested default). The homeworld square is
		# explored on this player's layer at setup (rules §2) — no card is
		# drawn from the deck for it.
		events.append(
			GameEvent.new(&"civ_chosen")
			.with_data({
				"player_id": pid,
				"civ": String(cmd.civ),
			})
		)
		events.append(
			GameEvent.new(&"player_set_up")
			.with_data({
				"player_id": pid,
				"civ": cmd.civ,
				"square": cmd.homeworld_square,
			})
			.with_audience([pid])
		)
		var hw_card := SystemCard.new(&"homeworld")
		hw_card.data["civ"] = String(cmd.civ)
		events.append(
			GameEvent.new(&"square_explored")
			.with_data({
				"player_id": pid,
				"square": MapData.square_id(cmd.homeworld_square),
				"card": hw_card.to_dict(),
			})
			.with_audience([pid])
		)
	events.append(
		GameEvent.new(&"setup_complete")
		.with_data({"player_count": state.active_player_ids().size()})
	)
	return events
