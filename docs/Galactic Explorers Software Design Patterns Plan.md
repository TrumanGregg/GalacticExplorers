# **Galactic Explorers: Software Design Patterns Plan** 

_Companion to the Galactic Explorers rules document. This is a plan for how to structure the game's code, not a set of game rules. Where a pattern depends on a rule that is still open, the rule is named so the code can stay flexible._ 

## **1. Goals and Constraints** 

The rules document sets the constraints that drive these choices: 

- **Simultaneous phases.** Every phase is resolved for all players at the same time (Section 4 of the rules). 

- **Hidden information.** Each player has their own map layer. Pings, ship reveals and broadcasts show different things to different players. 

- **Heavily data-driven content.** Modules, hulls, system cards, alien civilizations and missions all have numbers the designer expects to rebalance. 

- **Many open rules.** The rules document has many open items (combat with several ships, deals, diagonal adjacency, and more). The code must make each open rule a small, swappable piece. 

- **Balance testing.** The designer wants to simulate many combats and games. 

- **Platform not decided.** The patterns below are language-neutral. Code samples are TypeScriptstyle pseudocode. 

**Guiding principle:** a pure rules engine at the center, with everything else (UI, networking, AI players, simulators) around it. 

## **2. Architecture Overview** 

|Layer|Responsibility|Depends on|
|---|---|---|
|**Content data**|JSON or spreadsheet tables for hulls, modules,<br>cards, civilizations, missions and tuning numbers|Nothing|
|**Rules engine**|Game state, command validation, phase resolution,<br>combat, effects, events. No UI code, no network<br>code|Content data|
|**Projection layer**|Builds what each player is allowed to see from the<br>full state|Rules engine|
|**Clients**|UI, hot-seat or online play, bot players|Projection layer,<br>command interface|
|**Tools**|Balance simulator, replay viewer, rules test harness|Rules engine|



The engine takes **commands** in and emits **events** out. Nothing else changes game state. 

## **3. Pattern Map: Game Feature to Pattern** 

|Game feature (rules<br>section)|Pattern|Why it fits|
|---|---|---|
|Six-phase round (4)|**State machine**|Each phase is a state with a clear entry,<br>resolution and exit.|
|Secret simultaneous<br>orders (4.1, 4.3)|**Command**with commit and<br>reveal|Players submit commands in secret. The<br>engine resolves them all at once.|
|Per-player map layers<br>and ping reveals (2, 4.2)|**Projection**(view model per<br>player) plus**Observer**for<br>broadcasts|One true state, many filtered views.|
|Dice log, replays,<br>debugging (7, 14)|**Event sourcing**|Every change is an event, so any game can<br>be replayed or inspected.|
|Ships built from modules<br>and Hull Space (6)|**Composite**or**entity-**<br>**component**, with**Builder**<br>and**Specification**|Ships are assemblies. The Hull Space limit is<br>a validation rule.|
|Combat sequence (7.2)|**Pipeline**(chain of<br>responsibility)|Torpedoes, interception, damage and<br>shields are ordered steps.|
|Crew, alien tech,<br>civilization abilities (6.6,<br>10, 11)|**Modifier stack**and**event**<br>**hooks**|Many small effects change numbers or<br>trigger on events.|
|System cards (8)|**Factory**plus**Strategy**per<br>card type|Each card type has its own reveal behavior.|
|Missions (10, 11)|**Observer**plus per-mission<br>**state machine**|Missions watch events and track their own<br>progress.|
|Pirates and Merchants<br>spawning (9)|**Factory**plus**Specification**|Spawn conditions are rules. The ships come<br>from presets.|
|Star Eater phases (12)|**State**pattern|Each phase has its own attacks and<br>conditions.|
|Dice (all)|**Dependency injection**of a<br>seeded random source|Tests and simulations must be repeatable.|
|Simultaneous actions on<br>the same target (4.5)|**Mediator**(arbiter) with a<br>conflict-resolution**Strategy**|The current default is random order, which<br>may change.|
|Open rules and variants<br>(15)|**Configuration flags**plus<br>**Strategy**|Each open rule becomes a swappable<br>policy.|
|Onlineplayand hot-seat|**Command**over an|The host holds the truth. Clients see|



|Game feature (rules<br>section)|Pattern|Why it fits|
|---|---|---|
||authoritative host, plus<br>**Observer**|projections.|
|Balance simulation (14)|**Strategy**for bot policies|Bots plug into the same command<br>interface as humans.|



## **4. Core Patterns in Detail** 

### **4.1 Round State Machine and Command Resolution** 

The round is a state machine. Each state collects input, then resolves. 

Round = [ Movement, PingExploration, PlayerInteraction, Combat, Action, Upkeep ] 

for each phase: phase.collect(commands from all players)     // secret, simultaneous when all players have submitted (or passed): events = phase.resolve(state, commands)  // one deterministic step state  = apply(state, events) 

Points to keep: 

- **Commit, then resolve.** Commands are stored hidden until every player has submitted. Resolution never depends on submission order. 

- **Movement is the only phase with a secret command that includes a choice of fly dark or ping.** Later phases mostly react to what happened. 

- **One interface for every phase.** A <mark>Phase</mark> has <mark>collect</mark> , <mark>isComplete</mark> and <mark>resolve</mark> . New phases or changes only touch one class. 

- **Same-target conflicts** go through an <mark>ActionArbiter</mark> (Mediator). The current rule is random order. Swap the policy without touching the phase code. 

### **4.2 Authoritative State and Per-Player Projection** 

This is the most important pattern for hidden information. 

- **One authoritative** **<mark>GameState</mark>** holds everything: every player's map layer, ship locations, hidden choices. 

- **<mark>projectFor(playerId)</mark>** returns only what that player may know. Clients never receive the full state. 

- **Map layers** are a structure of <mark>layers[playerId][square] = exploredContents | unexplored</mark> . 

- **A ping** is a function that reads all layers at one square and returns a reveal for the pinging player only: 

resolvePing(state, pinger, square): explore square on layers[pinger] if unexplored 

reveal = { for each player p: layers[p][square] }       // only to pinger ships  = shipsAt(square, range = pinger.sensors.range)  // only to pinger emit Event.Revealed(to = pinger, reveal, ships) emit Event.Broadcast(to = all, square)                  // location only 

- **Events carry an audience** <mark>(to = pinger</mark> or <mark>to = all</mark> ). The projection layer uses the audience to decide who gets each event. This keeps secrets from leaking in the network messages or the replay. 

- **Open rule isolation:** what is shared between layers (ships, Pirates, colonies) is an open rule. Keep "which layer owns this thing" in one place so the answer can change. 

### **4.3 Event Sourcing and the Event Bus** 

- Every state change is an **event** <mark>(ShipMoved</mark> , <mark>PingResolved</mark> , <mark>DiceRolled</mark> , <mark>DamageApplied</mark> , <mark>WealthGained</mark> , <mark>RenownGained</mark> , <mark>ShipDestroyed</mark> ). 

- State is rebuilt by applying events in order. This gives replays, a visible dice log, bug reports that can be re-run, and a stream for the balance simulator. 

- An **event bus** lets other systems react without being wired together. Missions, crew abilities and the Renown win check subscribe to events. 

- **Win check:** one subscriber watches <mark>RenownGained</mark> and ends the game at 10 Renown. Tiebreakers (open) live in this one place. 

### **4.4 Ship Composition** 

Ships are assemblies of data-defined parts, not a class hierarchy. 

- **Hull** (data): Hull Space, upgrade options. 

- **Module** (data plus behavior tags): cost in Hull Points, type (drive, weapon, shield, storage, crew, sensor), and the effects it provides. 

- **Ship** (runtime): a hull, a list of modules, and damage tracked per module. 

- **Builder** assembles a ship and rejects invalid ones. A **Specification** object checks each rule so errors are specific: 

ShipSpec = [ totalHullPoints <= hull.hullSpace, exactly one drive, at most one of each crew type, crew modules have valid slots ] 

- **Avoid** subclasses like <mark>DestroyerShip</mark> or <mark>PirateShip</mark> . Pirates, Merchants and alien ships are just ships built from preset data. 

- **Damaged modules** are a state on the module instance, so the rule "damaged modules are inoperable" is checked in one place when effects are collected. 

### **4.5 Combat Pipeline** 

The combat sequence is an ordered pipeline of steps. Each step reads and updates a shared combat context and emits events. 

CombatPipeline = [ TorpedoStep,          // fire first InterceptStep,        // lasers and fighters roll to intercept DamageStep,           // lasers and railguns ShieldStep,           // shields absorb, lasers halve vs shields HullAssignmentStep    // non-drive systems first ] 

- **Each step is its own class or function** with its own tests. 

- **Weapons are Strategies.** A torpedo, laser, railgun and nano swarm each implement <mark>fre(context)</mark> i . New weapons add a class, not a branch in a giant function. 

- **Modifiers hook into steps.** Examples: Befriended Fallen adds 1 projectile damage, Adamantium Armor reduces railgun rolls, the Asteroid Belt gives +1 and -1 damage. The pipeline asks each step for modifiers before rolling. 

- **Combat context** describes the participants. Right now it supports one side against one side (the rules say multi-ship combat is not fleshed out). Model participants as lists of sides from the start so the missing rule can be added later without rewriting the pipeline. 

- **Mandatory versus optional combat** (Pirates are mandatory unless you have the Pirate Captain) is a **Specification** that the Combat phase asks before creating a combat. 

### **4.6 Modifiers and Effect Hooks** 

Crew, alien technologies, civilization abilities, special systems and mission rewards all do the same kind of thing: change a number or react to an event. 

- **Modifier** : <mark>appliesTo(query)</mark> and <mark>adjust(value)</mark> . Example: Wealthy Merchant adds 1 Wealth when you sell Cargo. 

- **Triggered effect** : subscribes to an event and responds. Example: Distinguished Diplomat gains Wealth on <mark>MissionCompleted</mark> . 

- **Sources of effects** : a ship's modules and crew, the player's civilization, the current square's system card, active missions. A single **EffectCollector** gathers all active effects for a query, so the rule code never asks "which crew does this player have?". 

- **Order of application** is explicit (add, then multiply) so values like Nano Swarm ( <mark>Nd6 x N</mark> ) and shield halving stay predictable. 

### **4.7 System Cards, Civilizations and Missions** 

- **System cards** are data plus a behavior class registered by type: Alien Civilization (Dead or Alive), Habitable World, Mining Operation, Black Hole, Ancient Gateway, Supernova, Nebula, Asteroid Belt, Colossal Space Battle. A **Factory** builds a card from the deck data. Each card implements <mark>onExplore</mark> , <mark>onEnter</mark> and any special rules. 

- **Deck handling:** the rules say a card is drawn when a player explores a square on their layer. The deck is a seeded shuffled list owned by the engine. 

- **Civilizations** (Terra, Krypton, Draenor, Necrontyr): a data record for starting region, starting ship table, and a list of effects for the special ability. Missions are objects. 

- **Missions** are small **state machines** that subscribe to events. Example: Krypton's Codex counts genetic samples and, at 6, unlocks the homeworld takeover command. 

- **Alien civilizations** use **Template Method** or **Strategy** : all share "enter effect, missions, conquer, defense", and each type fills in the pieces. 

### **4.8 Spawning (Pirates and Merchants)** 

- A **SpawnRule** has a trigger (an event such as <mark>WorldColonized</mark> ) and a condition (a **Specification** ). It resolves during the Upkeep phase. 

- Pirates and Merchants are **ships from presets** placed at a computed square. They do not move, so no AI behavior is needed beyond "they exist and take part in combat". 

- Use a **Null Object** behavior for them: they never choose commands. 

### **4.9 The Star Eater (State Pattern)** 

- Each phase is a state class: <mark>Approach</mark> , <mark>Skirmish</mark> , <mark>Finish</mark> , <mark>Final</mark> . The class owns its attacks, its entry conditions and its next state. 

- Health thresholds and phase conditions are data. The rules document flags a conflict between them, so keep both as data and let the designer pick. 

- Boss attacks are **Strategies** <mark>(LaunchTheSwarm</mark> , <mark>Crunch</mark> , <mark>StarConsumption</mark> ) so they can be reordered or retuned. 

### **4.10 Randomness** 

- Inject a **<mark>Random</mark> interface** . The engine never calls a global random function. 

- Seed it per game. Record the seed and every roll in events. 

- Tests and the simulator replace it with a fixed or scripted source. 

## **5. Handling Open Rules** 

The rules document marks many rules as open. Treat each as a **policy** with a default. 

|Open rule|Policy interface|Default from the rules doc|
|---|---|---|
|Diagonal adjacency|AdjacencyRule|Top, bottom, left, right only|
|Combat with several ships|CombatSideBuilder|One-on-one only, flagged as<br>unfinished|
|Deals and fight declarations|InteractionRule|Secret fight declaration, combat if<br>either fights|
|Same-target simultaneous actions|ActionArbiter|Random order|
|Combat against Merchants,|MandatoryCombatRule|Optional (Pirates are mandatory)|



|Open rule|Policy interface|Default from the rules doc|
|---|---|---|
|Aliens, ground-to-space|||
|What is shared between layers|LayerOwnershipRule|Ships shared, system contents per<br>layer|
|Homeworld square choice|HomeworldSelection|Secret, simultaneous, ship starts<br>there|
|Total damage a ship can take|DamageCapacityRule|Equals Hull Space|
|Starting ship roll|StartingShipRoll|To be confirmed|
|Renown of player ships|RenownValueRule|Equals the player's Renown total|
|Tiebreaker at 10 Renown|TiebreakerRule|Not defined|



- Each policy has its default registered in one **configuration file** next to the numbers. 

- Gametest changes (for example doubled Hull Space) are **configuration overlays** applied over the base data, not code changes. 

- When the designer settles a question, change the config or swap the policy class. No other code should need to change. 

## **6. Networking and Clients** 

- **Authoritative host:** one process owns the <mark>GameState</mark> . Hot-seat, online and bots all talk to it through the same command interface. 

- **Clients send commands, receive projected events.** Never send the full state. 

- **Bot players** implement the same <mark>decide(projection) -> commands</mark> interface as the UI. This also powers single-player testing. 

- **Simultaneous input:** the host collects commands until every active player has submitted, then resolves. 

- **Reconnection:** because state is rebuilt from events, a client can request "all events visible to me so far". 

## **7. Testing and Balance Tools** 

- **Rules tests:** feed a state plus commands to the engine and assert on the events. Combat steps, spawn rules and effect modifiers all get small tests. 

- **Golden replays:** a recorded game (seed plus commands) becomes a regression test. 

- **Combat simulator:** runs the combat pipeline thousands of times with a seeded random source. Useful for the designer's laser and torpedo balance work. 

- **Full-game simulator:** bot players play complete games to find runaway strategies and measure game length against the 10 Renown goal. 

- **Config diffing:** compare results across two config versions (for example base versus doubled Hull Space). 

## **8. Anti-Patterns to Avoid** 

- **God object game state with methods that do everything.** Keep state as data and put rules in separate functions or classes. 

- **Inheritance trees for ships, cards or crew.** Use data and composition. 

- **Hardcoded numbers.** Every cost, damage value and threshold lives in data. 

- **UI-driven rules.** A rule must be testable with no screen. 

- **Global singletons for random numbers or state.** Pass them in. 

- **Leaking hidden state to clients.** Always send projections. 

- **Resolving in submission order.** Simultaneous phases must produce the same result regardless of who submitted first. 

## **9. Suggested Module Layout** 

/data           hulls, modules, cards, civilizations, missions, tuning, config overlays 

/engine /state      GameState, map layers, ships, players /commands   command types and validation (Specifications) 

/phases     Movement, PingExploration, PlayerInteraction, Combat, Action, Upkeep /combat     pipeline steps, weapons, combat context /effects    modifiers, triggered effects, EffectCollector /content    system card behaviors, civilizations, missions, boss /events     event types, event bus, event log /policies   open-rule policies and defaults /projection     projectFor(player), event audience filtering /clients        ui, hot-seat, network client, bots /tools          simulators, replay viewer, balance reports 

## **10. Build Order** 

This follows the build order in the rules document. 

1. **Data model, RNG interface and event log.** Everything else depends on these. 

2. **Ship composition and combat pipeline.** Test with the combat simulator first. 

3. **Map, map layers, projection and the Movement and Ping phases.** Prove hidden information works before adding content. 

4. **Round state machine** with Player Interaction, Combat, Action and Upkeep phases, using simple default policies. 

5. **Economy:** Wealth, Renown, Cargo, colonies, spawn rules, win check. 

6. **Effects system, crew, civilizations and system cards.** 

7. **Alien civilizations, missions and the Star Eater.** 

8. **Clients and bots,** then the full-game simulator and balance tools. 

## **11. Open Technical Questions** 

- Language and platform (the rules document suggests a browser-based prototype). 

- Hot-seat only, or online play from the start. 

- Whether bots are needed for the first version, or only for the simulator. 

- • How much of the UI is needed before the engine is trusted (a text-only front end may be enough for early testing). 

- Whether the content data should be edited by the designer in a spreadsheet and exported, or edited directly as JSON. 

