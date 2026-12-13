class_name GameEngine
extends RefCounted
## Facade of the rules engine. One instance per game: hot-seat (same process),
## online host, or a simulation.
##
## No nodes, no scenes, no autoloads, no global state: two Engine instances in
## the same process must not affect each other (there is a test for this).
##
## Flow: submit(Command) -> Phase.accept (specs) -> when every active player
## has committed, Phase.resolve returns events -> StateReducer applies each
## event -> EventLog records it -> EventBus notifies subscribers.


var rng: GameRng
var state: GameState
var event_log: EventLog
var bus: EventBus
var context: EngineContext
## The shared system card deck (rules §8). Phases that explore squares
## (setup, ping) draw from it.
var card_factory: SystemCardFactory

var _current_phase: Phase
var _event_seq: int = 0
var _new_events: Array[GameEvent] = []


func _init(seed_value: int = 0) -> void:
	rng = GameRng.new(seed_value)
	state = GameState.new()
	event_log = EventLog.new(seed_value)
	bus = EventBus.new()
	context = EngineContext.new()
	context.rng = rng
	context.state = state
	context.event_log = event_log
	context.bus = bus
	context.policies = DefaultPolicies.new()
	card_factory = SystemCardFactory.new(rng, SystemCardData.deck_entries())


func add_player(player_id: int, name: String = "") -> PlayerState:
	var p := PlayerState.new(player_id, name)
	state.players[player_id] = p
	return p


func add_ship(ship: Ship) -> void:
	state.ships[ship.id] = ship


func set_phase(phase: Phase) -> void:
	_current_phase = phase
	phase.begin(context)
	_emit(GameEvent.new(&"phase_changed").with_data({"phase": phase.id}))


## Start the pre-round setup (civ + homeworld choice, then ship design in
## Step 2). The RoundMachine takes over in Step 5.
func begin_setup() -> void:
	set_phase(SetupPhase.new())


## Validates and stores a command. When every active player has committed to
## the current phase, the phase resolves and its events are applied.
## Resolution never depends on submission order.
func submit(cmd: Command) -> SpecResult:
	if state.is_over:
		return SpecResult.fail("The game is already over.")
	if _current_phase == null:
		return SpecResult.fail("No phase is active.")
	var result := _current_phase.accept(state, cmd)
	if result.is_ok and _current_phase.is_complete(state):
		_resolve_phase()
	return result


## Events emitted since the last call: what a client (hot-seat or network)
## would receive this turn.
func take_new_events() -> Array[GameEvent]:
	var out := _new_events
	_new_events = []
	return out


func _resolve_phase() -> void:
	var events := _current_phase.resolve(state, context)
	for ev in events:
		_emit(ev)
	_current_phase = null


func _emit(ev: GameEvent) -> void:
	_event_seq += 1
	ev.seq = _event_seq
	StateReducer.apply(state, ev)
	event_log.append(ev)
	bus.publish(ev)
	_new_events.append(ev)
