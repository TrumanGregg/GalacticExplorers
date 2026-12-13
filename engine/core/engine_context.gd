class_name EngineContext
extends RefCounted
## The bundle handed to phases, specs and combat steps so they never need
## globals. The Engine creates one per game instance and passes it in.


var rng: GameRng
var state: GameState
var event_log: EventLog
var bus: EventBus
## The swappable [OPEN]-rule policies (Step 4: adjacency, layer ownership).
var policies: DefaultPolicies
