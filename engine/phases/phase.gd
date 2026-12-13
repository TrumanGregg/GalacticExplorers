class_name Phase
extends RefCounted
## One phase of the round (or of setup).
##
## Simultaneous by design: a phase stores each player's command in `_pending`
## (hidden) and resolves only when `is_complete()` is true, i.e. when every
## active player has committed. Resolution reads all commands together, so
## the result never depends on submission order.
##
## `resolve()` must NOT mutate state: it returns events, and the engine feeds
## them through the StateReducer.


var id: StringName
var _ctx: EngineContext
## player_id -> Command, hidden until resolution.
var _pending: Dictionary = {}


func _init(phase_id: StringName) -> void:
	id = phase_id


## Called by the Engine when this phase becomes current.
func begin(ctx: EngineContext) -> void:
	_ctx = ctx
	_pending.clear()


## Validates and stores a command. Base class accepts nothing.
func accept(_state: GameState, _cmd: Command) -> SpecResult:
	return SpecResult.fail("Phase '%s' does not accept commands." % String(id))


## True when every active player has a pending command.
func is_complete(state: GameState) -> bool:
	return _pending.size() >= state.active_player_ids().size()


## Returns the events this phase produces. Must not mutate state.
func resolve(_state: GameState, _ctx: EngineContext) -> Array[GameEvent]:
	return []


func pending_command(player_id: int) -> Command:
	return _pending.get(player_id)


## Pending player ids in sorted order (stable ordering rule).
func pending_player_ids() -> Array[int]:
	var ids: Array[int] = []
	for pid in _pending:
		ids.append(int(pid))
	ids.sort()
	return ids
