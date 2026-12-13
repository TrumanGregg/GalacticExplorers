# **Galactic Explorers: Godot Implementation Plan** 

_Companion to the rules document and the Software Design Patterns Plan. This plan shows how each of the chosen patterns is built in Godot. Code samples are GDScript sketches for Godot 4.x. Check API names against the exact Godot version used._ 

## **1. Assumptions and Scope** 

- **Engine:** Godot 4.x with typed GDScript. **[OPEN]** exact version, and whether any part should be C#. 

- **Patterns covered:** state machine, command, projection, observer, event sourcing, composite, pipeline, modifier stack and event hooks, factory, specification, strategy, dependency injection of a seeded random source, mediator, and command over an authoritative host. 

- **Players:** 2 to 4, hot-seat first, then online. **[OPEN]** whether online play is needed for the first version. 

- **Rules still open** (combat with several ships, deals, diagonal adjacency, and others) are handled as swappable policies (Section 5.10), so none of them block the build. 

## **2. Core Principles in Godot** 

1. **The rules engine contains no nodes and no scenes.** It uses only <mark>RefCounted</mark> classes and <mark>Resource</mark> data. This makes it testable, runnable headless, and safe to run many copies for simulation. 

2. **The scene tree is only a view.** Scenes draw a projected view of the game and turn clicks into commands. 

3. **No autoloads for game state.** An autoload is one global instance, which breaks simulations that run many games. Autoloads are acceptable only for the network node and settings. 

4. **Everything that crosses the network or goes to disk is a** **<mark>Dictionary</mark> .** Every command and event has <mark>to_dict()</mark> and <mark>from_dict()</mark> . 

5. **Integers only in rules.** No floats in damage, costs or positions. Map squares are <mark>Vector2i</mark> . 

6. **Stable ordering.** Iterate players in sorted id order, and never use Godot's global random functions in rules code. 

## **3. Project Layout** 

res:// data/                 Resource files (.tres): hulls, modules, cards, civilizations, missions, tuning engine/ core/               GameState, GameRng, EngineContext, Engine (the facade) commands/           Command and its subclasses, CommandRegistry specs/              Spec, AllOf, SpecResult and rule specifications phases/             Phase base, RoundMachine, one script per phase events/             GameEvent, EventBus, EventLog, StateReducer 

ships/              Ship, ModuleInstance, ShipFactory combat/             CombatContext, CombatStep scripts, CombatPipeline, WeaponBehavior scripts effects/            Modifier, TriggeredEffect, EffectCollector content/            system card behaviors, civilizations, missions, Star Eater policies/           open-rule policies and defaults arbiter/            ActionArbiter and ordering policies projection/           Projection (state and event filtering per player) net/                  SessionTransport, LocalTransport, NetworkTransport, NetNode ui/                   scenes and scripts for the map, ship sheet, HUD, dice log bots/                 BotPlayer strategies tools/                headless simulators and replay tools tests/                unit and replay tests 

## **4. Pattern to Godot Map** 

|Pattern|Godot construct|Main files|
|---|---|---|
|Dependency<br>injection of a<br>seeded random<br>source|GameRng(wraps<br>RandomNumberGenerator) passed into<br>constructors|engine/core/game_rng.gd|
|Command|Commandclasses with<br>to_dictand<br>from_dict|engine/commands/|
|Specification|Specclasses returning a<br>SpecResult|engine/specs/|
|State machine|Phaseclasses driven by<br>RoundMachine|engine/phases/|
|Event sourcing|GameEvent,<br>EventLog,<br>StateReducer|engine/events/|
|Observer|EventBusfor the engine, Godot<br>signalfor the<br>UI|engine/events/event_bus.gd|
|Projection|Projectionstatic functions|projection/projection.gd|
|Composite|Shipmade of<br>ModuleInstanceobjects, plus<br>AllOfspecs|engine/ships/|
|Factory|Registries that map ids to scripts|engine/ships/ship_factory.gd,<br>card factory|
|Strategy|Behavior classes chosen by data id|weapons, policies, boss attacks,<br>bots|
|Pipeline|CombatPipelinerunning<br>CombatStepobjects|engine/combat/|
|Modifier stack<br>and event hooks|Modifier,<br>TriggeredEffect,<br>EffectCollector|engine/effects/|
|Mediator|ActionArbiter|engine/arbiter/|



|Pattern|Godot construct|Main files|
|---|---|---|
|Command over an<br>authoritative host|@rpcfunctions on a network node, host owns<br>the<br>Engine|net/|



## **5. Pattern Implementations** 

### **5.1 Dependency Injection of a Seeded Random Source** 

Build this first, because every dice roll depends on it. 

# engine/core/game_rng.gd class_name GameRng extends RefCounted var _rng := RandomNumberGenerator.new() func _init(seed_value: int = 0) -> void: _rng.seed = seed_value 

func roll(sides: int = 6) -> int: return _rng.randi_range(1, sides) 

func get_state() -> int: return _rng.state 

func set_state(value: int) -> void: _rng.state = value 

# tests: a scripted source for exact outcomes class_name ScriptedRng extends GameRng 

var _values: Array[int] 

func _init(values: Array[int]) -> void: _values = values 

func roll(_sides: int = 6) -> int: return _values.pop_front() 

- The <mark>Engine</mark> receives a <mark>GameRng</mark> in its constructor and passes it to phases and pipeline steps through an <mark>EngineContext</mark> . Rules code never calls <mark>randi()</mark> or creates its own generator. 

- Record the seed in the game log. Record each roll in a <mark>DiceRolled</mark> event so a replay needs no random source. 

### **5.2 Command** 

A command is a player's intent. It changes nothing by itself. 

# engine/commands/command.gd class_name Command extends RefCounted var player_id: int var type: StringName func to_dict() -> Dictionary: return {"type": type, "player_id": player_id} 

# engine/commands/move_command.gd class_name MoveCommand extends Command var destination: Vector2i var ping: bool   # false means fly dark 

func _init(pid: int, dest: Vector2i, do_ping: bool) -> void: player_id = pid type = &"move" destination = dest ping = do_ping 

func to_dict() -> Dictionary: return {"type": type, "player_id": player_id, "dest": [destination.x, destination.y], "ping": ping} 

- **Command types:** <mark>MoveCommand</mark> , <mark>DealCommand</mark> , <mark>FightChoiceCommand</mark> , <mark>ActionCommand</mark> , <mark>SetupCommand</mark> (civilization, homeworld square, ship design), <mark>PassCommand</mark> . 

- **<mark>CommandRegistry.build(dict)</mark>** turns a dictionary back into the right subclass. It uses a table from <mark>type</mark> to script, so new commands are one new line. 

- **Never trust the sender.** The host sets <mark>player_id</mark> from the network peer, not from the message (Section 5.14). 

### **5.3 Specification** 

Specifications validate commands and ships and explain why they fail. 

# engine/specs/spec.gd class_name Spec extends RefCounted func check(_ctx: Dictionary) -> SpecResult: return SpecResult.ok() 

# engine/specs/all_of.gd   (composite of specs) class_name AllOf extends Spec var specs: Array[Spec] = [] 

func check(ctx: Dictionary) -> SpecResult: for s in specs: var r := s.check(ctx) if not r.is_ok: return r return SpecResult.ok() 

- **Examples:** <mark>HullSpaceSpec</mark> (modules fit the hull), <mark>OneDriveSpec</mark> , <mark>UniqueCrewSpec</mark> , <mark>AdjacentMoveSpec</mark> (uses the adjacency policy), <mark>DriveAllowsMoveSpec</mark> , <mark>MandatoryPirateCombatSpec</mark> , <mark>SpawnConditionSpec</mark> . 

- Each <mark>Phase.accept()</mark> builds an <mark>AllOf</mark> for the command type. The UI uses the same specs to grey out illegal choices. 

- <mark>SpecResult</mark> carries <mark>is_ok</mark> and a plain-text <mark>reason</mark> for the UI and for tests. 

### **5.4 State Machine** 

The round has six phases: Movement, Ping and Exploration, Player Interaction, Combat, Action, Upkeep. 

# engine/phases/phase.gd class_name Phase extends RefCounted 

var id: StringName var _pending: Dictionary = {}   # player_id -> Command, hidden until resolve 

func begin(_state: GameState) -> void: _pending.clear() func accept(state: GameState, cmd: Command) -> SpecResult: return SpecResult.ok()   # overridden: build specs, store the command 

func is_complete(state: GameState) -> bool: return _pending.size() >= state.active_player_ids().size() 

func resolve(_state: GameState, _ctx: EngineContext) -> Array[GameEvent]: return []   # overridden, must not mutate state 

# engine/phases/round_machine.gd class_name RoundMachine extends RefCounted 

var phases: Array[Phase] = [] var index: int = 0 

func current() -> Phase: return phases[index] 

func advance(state: GameState) -> void: index = (index + 1) % phases.size() if index == 0: state.round_number += 1 current().begin(state) 

- **Simultaneous by design.** A phase stores each player's command in <mark>_pending</mark> and resolves only when <mark>is_complete()</mark> is true. Resolution reads all commands together, so the result never depends on submission order. 

- **<mark>resolve()</mark> returns events and does not change state.** The engine applies them (Section 5.5). 

- Phases that need no input (Upkeep, Ping resolution) complete immediately. 

- The Star Eater uses the same idea as its own small state machine (Section 5.12). 

### **5.5 Event Sourcing** 

# engine/events/game_event.gd class_name GameEvent extends RefCounted 

var seq: int var type: StringName var data: Dictionary = {} var audience: Array[int] = []   # empty means every player 

# engine/events/state_reducer.gd   (the ONLY place state changes) class_name StateReducer 

static func apply(state: GameState, ev: GameEvent) -> void: match ev.type: &"ship_moved": state.ships[ev.data.ship_id].square = Vector2i(ev.data.to[0], ev.data.to[1]) &"square_explored": state.layers[ev.data.player_id][_key(ev.data.square)] = ev.data.card &"wealth_gained": state.players[ev.data.player_id].wealth += ev.data.amount &"renown_gained": state.players[ev.data.player_id].renown += ev.data.amount # one branch per event type 

- **Flow:** command, then specs, then phase <mark>resolve()</mark> returns events, then <mark>StateReducer.apply()</mark> for each event, then <mark>EventLog.append()</mark> , then <mark>EventBus.publish()</mark> . 

- **Event types:** <mark>ship_moved</mark> , <mark>ping_resolved</mark> , <mark>square_explored</mark> , <mark>ships_revealed</mark> , <mark>location_broadcast</mark> , <mark>dice_rolled</mark> , <mark>damage_applied</mark> , <mark>module_damaged</mark> , <mark>ship_destroyed</mark> , <mark>wealth_gained</mark> , <mark>renown_gained</mark> , <mark>mission_progressed</mark> , <mark>phase_changed</mark> , <mark>game_won</mark> . 

- **Replay and save:** write the seed and all events with <mark>FileAccess</mark> and <mark>JSON.stringify</mark> . Loading applies the reducer to an empty state. Convert <mark>Vector2i</mark> values to arrays before writing, because JSON does not keep them. 

- **Win check:** a subscriber on <mark>renown_gained</mark> emits <mark>game_won</mark> at 10 Renown. The tiebreaker policy (open) lives here. 

### **5.6 Observer** 

Two observers with different jobs: 

# engine/events/event_bus.gd   (engine side, one per game instance) class_name EventBus extends RefCounted 

var _subs: Dictionary = {}   # StringName -> Array[Callable] 

func subscribe(event_type: StringName, handler: Callable) -> void: 

_subs.get_or_add(event_type, []).append(handler) 

func publish(ev: GameEvent) -> void: 

for handler in _subs.get(ev.type, []): handler.call(ev) 

- **Engine** **<mark>EventBus</mark> :** missions, crew abilities, spawn rules and the win check subscribe to event types. It is a plain object, not an autoload, so each game and each simulation has its own. 

- **Godot signals:** the client session exposes <mark>signal events_received(events: Array)</mark> . UI scenes connect to it and redraw. The UI never subscribes to the engine bus. 

- Keep handlers free of side effects on state. A handler that needs to change state emits new events, which go through the reducer. 

### **5.7 Projection** 

The host holds one true <mark>GameState</mark> . Each client sees only a projection. 

# projection/projection.gd class_name Projection 

static func state_for(state: GameState, player_id: int) -> Dictionary: return { "round": state.round_number, "phase": state.phase_id, "my_layer": state.layers[player_id],          # only my own map layer "my_ship": state.ships_of(player_id), "scores": state.public_scores(),              # renown is public "broadcasts": state.broadcast_squares,        # pinged squares everyone saw 

} 

static func events_for(events: Array[GameEvent], player_id: int) -> Array[GameEvent]: var out: Array[GameEvent] = [] for ev in events: if ev.audience.is_empty() or ev.audience.has(player_id): out.append(ev) 

return out 

- **A ping produces separate events per audience:** <mark>ships_revealed</mark> and <mark>layers_revealed</mark> with <mark>audience = [pinger]</mark> , and <mark>location_broadcast</mark> with an empty audience (everyone). The filter then keeps secrets out of network messages and client logs. 

- **Secret commands** (movement choice, fight declarations) are never in any projection until the phase resolves. 

- **Map layers** are <mark>layers[player_id][square_key]</mark> . Which layer owns ships, colonies and Pirates is an open rule, so it is wrapped in one function ( <mark>LayerOwnershipRule</mark> ). 

- The hot-seat client must also use a projection, and the UI needs a "pass the device" screen between players. 

### **5.8 Composite** 

A ship is a composite of modules. Specs are composites of smaller specs ( <mark>AllOf</mark> , Section 5.3). 

# engine/ships/ship.gd class_name Ship extends RefCounted 

var id: int var hull: HullData                 # shared read-only Resource var modules: Array[ModuleInstance] = [] var square: Vector2i 

func hull_points_used() -> int: var total := 0 for m in modules: total += m.data.hull_points return total func free_hull_space() -> int: return hull.hull_space - hull_points_used() 

# engine/ships/module_instance.gd class_name ModuleInstance extends RefCounted 

var data: ModuleData   # shared read-only Resource var damage: int = 0 

func is_operable() -> bool: 

return damage < data.hull_points 

- **Data resources:** <mark>HullData</mark> (hull space, upgrade options) and <mark>ModuleData</mark> (id, kind, hull points, behavior id) are <mark>Resource</mark> scripts with <mark>@export</mark> fields, edited in the Godot inspector and saved as <mark>.tres</mark> . 

- **Never mutate a shared** **<mark>Resource</mark> at runtime.** All changing values (damage, cargo carried) live in the <mark>RefCounted</mark> instance. 

- Pirates, Merchants and alien ships are ships built from preset data. They do not get their own classes. 

### **5.9 Factory** 

# engine/ships/ship_factory.gd class_name ShipFactory 

static func build(hull: HullData, modules: Array[ModuleData], next_id: int) -> Ship: var ship := Ship.new() ship.id = next_id ship.hull = hull for m in modules: var inst := ModuleInstance.new() inst.data = m ship.modules.append(inst) return ship 

# engine/content/card_factory.gd class_name SystemCardFactory 

const BEHAVIORS := { 

&"mining_operation": preload("res://engine/content/cards/mining_operation.gd"), &"habitable_world": preload("res://engine/content/cards/habitable_world.gd"), &"supernova": preload("res://engine/content/cards/supernova.gd"), # one line per card kind 

} 

static func create(data: SystemCardData) -> SystemCardBehavior: return BEHAVIORS[data.kind].new(data) 

- **Other factories:** <mark>PirateFactory</mark> and <mark>MerchantFactory</mark> (preset ships), <mark>MissionFactory</mark> , <mark>CivilizationFactory</mark> , <mark>CommandRegistry</mark> . 

- Registries use <mark>preload</mark> constants so scripts do not depend on each other (this avoids circular reference problems). 

- The ship Builder validates with the <mark>HullSpaceSpec</mark> before returning a ship. 

### **5.10 Strategy** 

Use a Strategy wherever behavior varies by data or by an open rule. 

# engine/combat/weapons/weapon_behavior.gd class_name WeaponBehavior extends RefCounted func fire(_ctx: CombatContext, _module: ModuleInstance) -> void: pass   # Torpedo, Laser, Railgun, NanoSwarm each override this 

# engine/policies/adjacency_rule.gd class_name AdjacencyRule extends RefCounted 

func neighbors(_square: Vector2i) -> Array[Vector2i]: return [] 

# OrthogonalAdjacency returns up, down, left, right (the current rule). # EightWayAdjacency also returns diagonals (the optional rule). 

|Variation|Strategy class|Default|
|---|---|---|
|Weapon behavior|TorpedoBehavior,<br>LaserBehavior,<br>RailgunBehavior,<br>NanoSwarmBehavior|By module data|
|Adjacency|OrthogonalAdjacency,<br>EightWayAdjacency|Orthogonal|
|Same-target conflicts|RandomOrderPolicy|Random order|
|Combat against non-Pirate<br>enemies|MandatoryCombatRule|Optional|
|Combat with several ships|CombatSideBuilder|One on one, flagged<br>unfinished|
|Fight declaration|InteractionRule|Secret declaration|
|Star Eater attacks|LaunchTheSwarm,<br>Crunch,<br>StarConsumption|By boss phase|
|Bot behavior|BotStrategy|Random legal moves|



All policies are registered in one <mark>engine/policies/default_policies.gd</mark> file. Gametest changes (for example doubled Hull Space) are a second data overlay, not code. 

### **5.11 Pipeline** 

# engine/combat/combat_step.gd class_name CombatStep 

extends RefCounted 

func run(_ctx: CombatContext) -> void: pass 

# engine/combat/combat_pipeline.gd class_name CombatPipeline extends RefCounted 

var steps: Array[CombatStep] = [] 

func run(ctx: CombatContext) -> Array[GameEvent]: for step in steps: step.run(ctx) 

return ctx.events 

- **Steps in order:** <mark>TorpedoStep</mark> , <mark>InterceptStep</mark> , <mark>DamageStep</mark> , <mark>ShieldStep</mark> , <mark>HullAssignmentStep</mark> . This matches the combat sequence in the rules document. 

- **<mark>CombatContext</mark>** holds the sides, the <mark>GameRng</mark> , the <mark>Ef</mark> f <mark>ectCollector</mark> , and the events produced. Steps write events to it and never touch <mark>GameState</mark> directly. 

- **Sides are lists from day one,** even though only one-on-one combat is defined. When the multiship rules arrive, the pipeline does not change. 

- Each step has its own tests using <mark>ScriptedRng</mark> . 

### **5.12 Modifier Stack and Event Hooks** 

# engine/effects/modifier.gd class_name Modifier extends RefCounted 

var query: StringName      # e.g. &"projectile_damage" var priority: int = 0      # lower runs first: additions before multipliers var source: StringName 

func applies(_ctx: Dictionary) -> bool: return true 

func apply(value: int, _ctx: Dictionary) -> int: return value 

# engine/effects/effect_collector.gd class_name EffectCollector extends RefCounted 

var _mods: Array[Modifier] = [] 

func value(query: StringName, base: int, ctx: Dictionary = {}) -> int: 

var relevant := _mods.filter(func(m): return m.query == query and m.applies(ctx)) relevant.sort_custom(func(a, b): return a.priority < b.priority) var result := base for m in relevant: result = m.apply(result, ctx) 

return result 

- **Modifier sources:** ship modules and crew, the player's civilization, the current square's system card (Asteroid Belt), alien technology, and active missions. 

- **Example queries:** <mark>projectile_damage</mark> (Befriended Fallen +1), <mark>railgun_roll</mark> (Adamantium Armor), <mark>wealth_from_cargo_sale</mark> (Wealthy Merchant +1), <mark>extra_movement</mark> (Terra ability). 

- **Event hooks:** a <mark>TriggeredEf</mark> f <mark>ect</mark> has <mark>attach(bus: EventBus, state: GameState)</mark> . It subscribes to event types and emits new events. Example: the Distinguished Diplomat subscribes to <mark>mission_completed</mark> and emits <mark>wealth_gained</mark> . 

- **Mission objects** are small state machines built on these hooks (for example Krypton's genetic sample count). 

- **The Star Eater** is a state machine of phase objects ( <mark>Approach</mark> , <mark>Skirmish</mark> , <mark>Finish</mark> , <mark>Final</mark> ), each owning its attack strategies. Thresholds are data because the rules document flags a conflict. 

### **5.13 Mediator** 

<mark>ActionArbiter</mark> sits between simultaneous <mark>ActionCommand</mark> objects so that they never need to know about each other. 

# engine/arbiter/action_arbiter.gd class_name ActionArbiter extends RefCounted 

var order_policy: OrderPolicy   # RandomOrderPolicy by default 

func resolve(actions: Array[ActionCommand], state: GameState, rng: GameRng) -> Array[ActionCommand]: 

# group actions by target (the same planet, civilization or Cargo), # order each group with the policy, and return the ordered list return order_policy.order(actions, rng) 

- The Action phase asks the arbiter for an ordering, then runs the ordered actions one at a time. Later actions on a taken target fail their specs and emit a <mark>action_failed</mark> event. 

- Because the order policy is a Strategy, the open rule "how to resolve same-target actions" is a one-class change. 

- The same Mediator idea applies to the Player Interaction phase when deals and fight choices are collected. 

### **5.14 Command Over an Authoritative Host** 

The host owns the only <mark>Engine</mark> . Clients send commands and receive filtered events. 

# net/session_transport.gd   (interface, so hot-seat and online share the same client code) class_name SessionTransport 

#### extends RefCounted 

signal events_received(events: Array) 

- func submit(_command: Command) -> void: pass 

   - **<mark>LocalTransport</mark> (hot-seat):** holds the <mark>Engine</mark> in the same process. <mark>submit()</mark> calls the engine directly and emits <mark>events_received</mark> with the projection for the current player. 

   - **<mark>NetworkTransport</mark> (online):** sends commands to the host using Godot's high-level multiplayer API. 

# net/net_node.gd   (a Node at the same NodePath on every peer) extends Node var engine: Engine                  # only set on the host var peer_to_player: Dictionary = {} # peer id -> player id 

@rpc("any_peer", "call_remote", "reliable") func submit_command(cmd: Dictionary) -> void: if not multiplayer.is_server(): return var peer := multiplayer.get_remote_sender_id() cmd["player_id"] = peer_to_player.get(peer, -1)   # never trust the client's id var result := engine.submit(CommandRegistry.build(cmd)) if not result.is_ok: reject_command.rpc_id(peer, result.reason) return _send_new_events() func _send_new_events() -> void: for peer in peer_to_player: var events := Projection.events_for(engine.take_new_events(), peer_to_player[peer]) receive_events.rpc_id(peer, events.map(func(e): return e.to_dict())) 

@rpc("authority", "call_remote", "reliable") func receive_events(events: Array) -> void: events_received.emit(events)   # forwarded to the client session 

@rpc("authority", "call_remote", "reliable") func reject_command(_reason: String) -> void: pass   # the UI shows the reason 

- **Host only:** validates every command, holds hidden commands until a phase completes, and runs resolution. 

- **Clients:** send commands, receive only events whose audience includes them, and rebuild a local view from those events. 

- **Network objects:** <mark>@rpc</mark> arguments must be plain data (dictionaries, arrays, numbers, strings). Convert all commands and events with <mark>to_dict</mark> and <mark>from_dict</mark> . Arrays lose their element type in transit, so retype them after receiving. 

- **Reconnection:** a client asks the host for every event visible to it so far and replays them. 

- **Web export:** ENet is not available in browser builds. If the game is exported to the web, use a WebSocket-based multiplayer peer instead. **[OPEN]** verify against the current Godot documentation. 

## **6. One Round, End to End** 

|Step|What happens|Patterns used|
|---|---|---|
|1|Players submit<br>MoveCommand(destination and fly<br>dark or ping) in secret|Command, Specification, Command<br>over host|
|2|When all are in, Movement resolves and emits<br>ship_movedevents|State machine, Event sourcing|
|3|Ping phase: each pinging player gets explore, reveal<br>and broadcast events|Projection, Observer|
|4|Player Interaction: deals and fight declarations<br>collected|Command, Mediator|
|5|Combat: pipeline runs per fight, Pirates are<br>mandatory unless the Pirate Captain is aboard|Pipeline, Strategy, Modifier stack,<br>Specification|
|6|Action: arbiter orders same-target actions, then<br>they resolve|Mediator, Command|
|7|Upkeep: missions scored, Pirates and Merchants<br>spawn|Observer, Factory, Specification|
|8|Win check on every<br>renown_gainedevent|Observer|



## **7. Testing and Tools** 

- **Unit tests:** use a Godot test framework (for example GUT or gdUnit4; check which supports the chosen Godot version). Test specs, pipeline steps, modifiers and the reducer with <mark>ScriptedRng</mark> . 

- **Replay tests:** a saved seed plus a command list must always produce the same events. 

- • **Headless simulators:** a script that extends <mark>SceneTree</mark> and runs with <mark>godot --headless --script res://tools/combat_sim.gd</mark> . It builds many <mark>Engine</mark> instances with different seeds and bot strategies and prints win rates and game lengths. 

- **Leak tests:** a test that runs a ping with two players and asserts the other player's event list contains only the broadcast. 

## **8. Gotchas to Plan For** 

- **Shared** **<mark>Resource</mark> objects:** two ships built from one <mark>ModuleData</mark> share it. Never write runtime values into it. 

- **No global state:** a second <mark>Engine</mark> in the same process must not affect the first, or the simulator breaks. 

- **JSON and** **<mark>Vector2i</mark> :** JSON does not store them. Always convert to arrays. 

- **Ordering:** sort player ids and square keys before iterating, so resolution is identical on host and in replays. 

- **Circular** **<mark>preload</mark> s:** use registries and string or <mark>StringName</mark> ids instead of scripts that load each other. 

- **Hot-seat secrecy:** a shared screen can leak secret commands. Use a pass-the-device screen and clear the view between players. 

- **Signals on** **<mark>RefCounted</mark> :** keep a reference to the emitter, or the object may be freed while the UI is still connected. 

## **9. Build Milestones in Godot** 

1. **Core:** <mark>GameRng</mark> , <mark>GameEvent</mark> , <mark>EventLog</mark> , <mark>StateReducer</mark> , <mark>EventBus</mark> , a tiny <mark>GameState</mark> , plus unittest setup. 

2. **Data:** <mark>HullData</mark> , <mark>ModuleData</mark> , and the first <mark>.tres</mark> files. <mark>Ship</mark> , <mark>ModuleInstance</mark> , <mark>ShipFactory</mark> , ship specs. 

3. **Combat:** pipeline, weapon strategies, modifiers, and the combat simulator. 

4. **Map and hidden information:** map layers, <mark>Projection</mark> , <mark>MoveCommand</mark> , Movement and Ping phases, with a leak test. 

5. **Round machine:** all six phases with default policies and the <mark>ActionArbiter</mark> . 

6. **Economy and content:** Wealth, Renown, win check, system cards, spawn rules, civilizations, missions. 

7. **Hot-seat UI:** map view, ship sheet, phase HUD, dice log, pass-the-device screen. 

8. **Network:** <mark>NetworkTransport</mark> , host validation, reconnection. 

9. **Aliens, Star Eater and bots,** then the full-game simulator. 

## **10. Open Questions** 

- Exact Godot 4.x version, and GDScript only or some C#. 

- Hot-seat first, or online from the start. Browser export changes the networking choice. 

- Which test framework to use. 

- Visual style of the map and ships (2D squares are enough for the first version). 

- Whether designers will edit content in the Godot inspector or in a spreadsheet that is imported into <mark>.tres</mark> files. 

