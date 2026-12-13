# **Galactic Explorers: Rules Document for AI Builders** 

_Compiled from the designer's working notes (Galactic_Explorers__TBG.docx). Gametest changes and the balance backlog are kept in a separate companion document._ 

## **0. How to Use This Document** 

This document is the source of truth for building **Galactic Explorers** , a 2 to 4 player competitive space exploration board game, as a digital or physical prototype. The original notes were rough, so each rule here is tagged: 

- **[RULE]** : a confirmed rule from the designer's notes. Implement exactly as written. 

- **[OPEN]** : undefined, contradictory or incomplete in the notes. Do **not** invent an answer silently. Use the suggested default, mark it clearly in the build, and keep it easy to change. All open items are collected in Section 15. 

**Instruction to the AI:** if you hit a situation this document does not cover, ask the designer before inventing a rule. Keep all numbers (costs, damage, thresholds) in one configuration file or table so they are easy to rebalance. The designer expects heavy balance iteration. 

## **1. Game Overview** 

- **Genre:** competitive exploration, trading and ship-combat board game with hidden information. 

- • **Players:** 2 to 4 players. At game setup, each player chooses 1 of the 4 playable civilizations: Terra (blue), Krypton (red), Draenor (orange) or Necrontyr (green). Any number of players may choose the same civilization. 

- **Core loop:** build a customizable ship, fly to unexplored star systems, reveal system cards, then trade, fight, colonize, complete alien missions and conquer alien worlds. Earn **Wealth** (currency) and **Renown** (victory points). 

- **Key tension:** hidden movement ("flying dark" versus "pinging"), a deck of system cards that creates varied encounters, and a late-game Star Eater boss that can destroy civilizations. 

- **Victory condition: [** RULE] The first player to reach 10 Renown wins. Renown functions like victory points (see Section 5.1). 

## **2. Components and Map** 

- **Map [RULE]:** the map is a grid of 13 squares in a diamond layout with rows of 1, 3, 5, 3 and 1 squares. Each square is one system, and its system card is drawn when a player explores it (Section 8). **Adjacent squares are the top, bottom, left and right squares. [OPEN] Diagonal squares could optionally count as adjacent. For now they do not** . 

- **System cards:** face-down cards placed on the map (see Section 8). 

- **Ship sheet per player:** hull type, module slots measured in Hull Space, hull damage and module damage tracking. 

- **Tokens and counters:** Wealth, Renown, Breakthroughs, Cargo, Colonial Detachments (the notes also call them Colony Habs), ship markers, Pirate and Merchant markers, colony markers, mining outpost markers, mission cards. 

- **Dice:** six-sided dice (d6) throughout. 

Map layout (each [ ] is one square). Columns are lettered A to E from the left and rows are numbered 1 to 5 from the top, so the top square is C1 and the center square is C3. 

[ ] [ ] [ ] [ ] [ ] [ ] [ ] [ ] [ ] [ ] [ ] [ ] [ ] 

Each civilization has a **starting region** of 5 squares in a plus shape. The center square C3 belongs to all four regions, and the squares B2, D2, B4 and D4 each belong to two regions. 

|Civilization|Starting region squares|
|---|---|
|Draenor|C1, B2, C2, D2, C3|
|Necrontyr|D2, C3, D3, E3, D4|
|Terra|C3, B4, C4, D4, C5|
|Krypton|B2, A3, B3, C3, B4|



**Map layers [RULE]:** each player has their own map layer. On a player's layer, every square is unexplored except the square that player picked for their homeworld. Because the layers are separate, homeworlds may share a square. 

- When a player **pings** a square, they explore that square on their own layer if it is still unexplored there (Section 8). 

- Pinging reveals **to the pinging player only what has been explored at that same square (same position) on every player's map layer. It does not reveal any other square, and o** ther players do not see what the pinging player sees. Pinging also reveals all other ships in that square to the pinging player. 

- Pinging also **broadcasts** the pinging player's location (their square) to every player. 

- A player never explores a square on another player's layer. They only see what is already explored there at the pinged square. 

**[OPEN]** What is shared between layers when players meet in the same square. Suggested default: ships fight in the same square regardless of layers, and each system's contents (system card, Pirates, Merchants, colonies, alien civilization) belong to the layer where it was explored. 

## **3. Resources and Terms** 

|Term|Meaning|
|---|---|
|**Wealth**|Currency. Buys ship modifications, hull upgrades and repairs, and|



|Term|Meaning|
|---|---|
||pays for a new ship if yours is destroyed.|
|**Renown (VP)**|Victory points. Gained mainly by destroying ships with higher<br>renown than yours and by completing missions for alien<br>civilizations.|
|**Breakthrough**|A tech/progress token. Spent on ship-type upgrades and various<br>alien missions. Gained from alien civilizations (for example The<br>Ancients, Technological aliens).**[OPEN]**the full list of sources is not<br>defined.|
|**Cargo**|Goods carried in Cargo modules. Collected at Mining Operations or<br>certain alien locations, deposited at the homeworld or other<br>Mining Operations, and sold for Wealth.|
|**Colonial Detachment**|Ground troops carried in Colonist modules. Used to silence ground-<br>to-space weapons and to colonize. Replenished only at your<br>homeworld unless a rule says otherwise.|
|**Hull Space**|The total capacity of a hull (Destroyer 10, Battleship 18,<br>Dreadnought 24), spent on modules and components.|
|**Hull Points**|The amount of Hull Space that a single module or component uses.<br>Example: a Destroyer has 10 Hull Space. A Warp Drive uses 4 Hull<br>Points, which leaves 6 Hull Points free for other modules and<br>components. See Section 6.|
|**Fly dark**|Move without revealing yourself.|
|**Ping**|Broadcast your square to every player, explore it on your own map<br>layer, and see what every map layer has explored at that square.<br>Only you see this. You also see all other ships in that square<br>(Section 2).|
|**Faction Fleet**|A player's combat force, which can appear as an ally or enemy<br>through effects such as the Colossal Space Battle.|



## **4. Turn Structure** 

A round has six phases, in this order **[RULE]** . In every phase, all players act **simultaneously** . 

### **4.1 Movement Phase** 

1. Command: every player secretly picks a destination square, moving with their drive (Warp Drive: one move to an adjacent system. Gate Drive: see Section 6). 

2. In the same command, choose whether to **fly dark** or **ping** at your new location. 

**Resolution:** once every player has committed their command, all movement is resolved at the same time. 

### **4.2 Ping and Exploration Phase** 

- **[RULE]** Every player who chose to **ping** resolves their ping at the same time. A player who flew dark does not ping, so they do not explore the square or reveal ships. They can still take an action in the square in the Action Phase. 

- **Explore:** the pinging player explores the square on their own map layer if it is unexplored there (Section 8). If they pinged a square they have been to before, they **explore another area in the system** (the "explore deeper" mechanic). 

- **Reveal explored squares:** the pinging player sees what every map layer has explored at that square. Only they see this (Section 2). 

- **Reveal ships:** the pinging player sees all other ships in that square. Only they see this. 

- **Broadcast:** the pinging player's square is broadcast to every player (Section 2). 

- **[RULE]** Sensors (Section 6.7) decide how far a ping reveals ships. Passive Sensors reveal all ships in the current square. Active Sensors reveal all ships in the current square and in all adjacent squares. A ping still explores only the current square, and only if it is unexplored. 

### **4.3 Player Interaction Phase** 

- **[RULE]** If 2 or more player ships are in the same square after the Ping and Exploration Phase, those players may make deals with each other or choose to fight each other. This happens simultaneously in every square. 

- **[OPEN]** What deals can include and how a choice to fight is declared. Suggested default: players may trade Wealth, Cargo and agreements freely, each player secretly declares "fight" or "do not fight" at the same time, and combat between two player ships happens if at least one of them chooses to fight. 

### **4.4 Combat Phase** 

- **[RULE]** After the Player Interaction Phase, combat is resolved at the same time in every square where a player ship meets another player's ship (and a player chose to fight) or an enemy ship. 

- • Each combat is resolved using the sequence in Section 7. 

- **[RULE]** Combat against Pirates is **mandatory** , because they attack you, unless you have the Pirate Captain crew member (Section 6.6). 

- **[OPEN]** Not yet fleshed out: how combat works when multiple player ships and/or enemy AI ships are in the same square. Do not invent rules for this. Still to be decided: who targets whom, how sides and allies form, and how damage is assigned between several opponents. Section 7.1's rule of adding allied forces together on each side is the only guidance so far. Until the designer defines it, implement only one-on-one combat. 

- **[OPEN]** Whether combat against other enemy ships (Merchants, Aliens, ground-to-space weapons) is mandatory or optional. Suggested default: it happens only if the player chooses to attack, unless a rule forces it. 

### **4.5 Action Phase** 

- Conduct **one action** at your current location: load cargo, colonize a planet, negotiate with an alien civilization, do a mission step, refit at a colony, and so on. 

- All players take their action at the same time, including players who flew dark. **[OPEN]** How to resolve it when several players act on the same target in the same square (for example colonizing the same planet or negotiating with the same alien civilization). Suggested default: resolve those actions in random order. 

### **4.6 Upkeep Phase** 

- Missions can be scored. 

- Merchants and Pirates spawn at valid locations (Section 9). 

## **5. Wealth, Renown, Bounties** 

### **5.1 Gaining Renown** 

1. **Destroy a ship with higher renown than you.** Base renown values of targets: 

   - Pirate ships: 4 

   - Aggressive Alien ships: 5 

   - Technological Alien ships: 6 

   - Star Eater: 7 

   - Homeworlds: 8 

2. **Complete a mission** for an alien civilization (individual mission rewards are in Sections 10 and 11). 

3. Reaching 10 Renown wins the game. Other effects are listed on specific cards (for example, siding with the Corporation in the Terra mission, or destroying the Star Eater after Galactic Terror gives +3). 

- **[OPEN]** Whether a player has a renown value of their own that others compare against. Suggested default: a player ship's renown equals that player's current Renown total. 

### **5.2 Gaining Wealth** 

1. **Bounties:** destroying a ship with a bounty pays **half that ship's Wealth value, rounded down** . All Pirate ships carry a bounty. Any ship that has attacked a Merchant ship also carries a bounty. 

2. **Cargo:** each Cargo deposited at your homeworld is worth **2 Wealth** . Each point of enemy Cargo destroyed is worth **1 Wealth** . 

3. **Alien civilizations:** each alien mission pays a Wealth reward. Any conquered alien location gives **1 Wealth** when conquered. 

4. **Supernova evacuation:** 2 Wealth per thing evacuated (Section 8.4c). 

- **[OPEN]** A ship's "Wealth value" for bounties. Suggested default: half its Hull Space (the notes say the Wealth cost of a ship is half its Hull Space). 

## **6. Ship Customization** 

A ship is a hull plus modules. Each module or component uses some of the hull's Hull Space, and the amount it uses is its Hull Points. In the tables below, Cost means the Hull Points a module uses. 

### **6.1 Hull Types** 

|Hull|Hull Space|Wealth upgrade bonus|
|---|---|---|
|Destroyer|10|May be upgraded via Wealth to gain one extra movement after<br>using FTL movement.|
|Battleship|18|May be upgraded via Wealth to carry one additional Crew|
|||Member of a type already on the ship.|
|Dreadnought|24|May be upgraded via Wealth to gain 6 extra Hull Points.|



- **Upgrade cost:** a hull-type upgrade costs the **Wealth cost = half the ship's Hull Space** . Separately, "upgrading a ship type" costs **1 Breakthrough and 5 Wealth** and applies only to that ship, not to all ships, so it is lost if the ship is destroyed. **[OPEN]** The two upgrade-cost statements overlap and need clarification: is the hull-type upgrade the same as the "ship type" upgrade? 

- **Repair to full health:** 1 Wealth (Destroyer), 2 (Battleship), 3 (Dreadnought). 

- **Refit:** at a Colony, a ship can be changed wholesale. Modules come fully stocked and repaired, **except Cargo** . 

- **Hull Points [RULE]:** Hull Points are the amount of Hull Space that a single module or component uses. Example: a Destroyer has 10 Hull Space. A Warp Drive uses 4 Hull Points, which leaves 6 Hull Points to allocate to other modules and components. **[OPEN]** How much total damage a ship can take, and what the Dreadnought upgrade's "6 extra Hull Points" means. Suggested default: a ship's damage capacity equals its Hull Space, and the upgrade adds 6 Hull Space. 

### **6.2 Drives (only 1 equipped)** 

|Drive|Cost|Effect|
|---|---|---|
|Warp Drive|4|Move 1 to a system adjacent to the current one.|
|Gate Drive|0|Move to anywhere with a friendly colony, friendly Alien<br>location, friendly homeworld, or an Ancient Gateway.|
|Ancient Gatecrasher Drive|0|The ship may appear anywhere but must be at an<br>Ancient Alien Location every third turn. Only works while<br>the Maverick Archeologist is aboard. Obtained via the<br>Archeologist (see 6.6).|



### **6.3 Weapons** 

|Weapon|Cost|Rules|
|---|---|---|
|Torpedo|4|Fires first. If shields arepenetrated,the firer chooses where damage|



|Weapon|Cost|Rules|
|---|---|---|
|||is assigned. Can be intercepted by a Laser that rolls**5 or 6**on its d6.|
|Laser|2|Fires normally. Can intercept torpedoes (roll of 5 or 6). Deals**half**<br>**damage to shields**.|
|Railgun|4|Fires normally. Deals**double damage to shielded ships**.|
|Nano Swarm|4|Obtained from The Fallen. Spend Cargo to amplify (Section 11.1).|



### **6.4 Storage Modules** 

|Module|Cost|Rules|
|---|---|---|
|Cargo|4|Holds one Cargo per module. Load at designated locations (Mining<br>Operations, certain Alien locations).|
|Colonist|4|Holds one Colonial Detachment per module. Replenished only at the<br>homeworld unless otherwise specified.|



### **6.5 Shields** 

|Shield|Cost|Rules|
|---|---|---|
|Shields +6|2|Absorbs the first 6 damage you take. Lasers deal half damage to this<br>value (rounded down).|
|Shields +26|8|Absorbs the first 26 damage you take. Same laser rule.|



- **[OPEN]** Alien presets reference Shields +13, and the Supernova references Shields +3. Neither is in the shield table. Suggested default: add +3 and +13 as shield tiers with costs to be set by the designer. 

### **6.6 Crew Members (only 1 of each type per ship)** 

Crew modules cost Hull Space (the cost is 2 for the standard ones). 

|Crew|Cost|Effect|
|---|---|---|
|Distinguished Diplomat|2|Gain 1 Wealth whenever you contact an Alien Location<br>peacefully (no combat). Also gain 1 Wealth whenever you<br>complete a mission.|
|Ace Pilot|2|**Launch Fighter:**may fire first and choose where damage is<br>assigned, counting as a Laser weapon. The module is<br>considered damaged if an enemy Laser rolls 4 or more.|
|Veteran Warrior|2|Can silence a ground-to-space Railgun without spending<br>anyColonial Detachment,regardless of the world's|



|Crew|Cost|Effect|
|---|---|---|
|||Colonial Detachment level.|
|Wealthy Merchant|2|Gain 1 additional Wealth whenever you sell any Cargo.<br>Refitting costs 1 less in total (must pay at least 1).|
|Pirate Captain|2|You may ally with Pirates during combat. Pirates do not<br>attack you, so combat against them is not mandatory.|
|Maverick Archeologist|2|At Ancient Dead Alien locations, may spend 2<br>Breakthroughs to gain the Ancient Gatecrasher Drive. Also<br>deals 1d6 extra damage (with one weapon) when fighting<br>the Star Eater or the Automatic Defence System.|
|Befriended Alien|2|Cannot be bought except at Alien Locations. Its effect<br>depends on which civilization it came from (below).|
|**Befriended Alien variant**<br>Variant|**s:**<br>Effect||
|Fallen|Your projectil|ie weapons deal 1 extra damage.|
|Devolved|**Launch Board**<br>equal to a d6<br>your oppone<br>exact formula|**ing Party:**may fire first and bypass Shields, dealing damage<br>roll based on your Colonial Detachment value compared to<br>nt's. You cannot choose where damage is assigned.**[OPEN]**<br>.|
|Aggressive|Torpedoes fir|ie again on a roll of 6 or more.|
|Peaceful|Treat as an ai|dditional Cargo space.|
|Technological|Gain 2 Wealt  i|h every time you gain 1 Breakthrough.|



- **[OPEN]** A comment in the notes asks whether Befriended Devolved and Befriended Aggressive aliens should exist as listed. They are included here pending the designer's decision. 

### **6.7 Sensors** 

|Sensor|Cost|Effect|
|---|---|---|
|Active Sensors|2|When pinging, reveals all ships in this system and all adjacent<br>systems. You still explore only the current system, if it is<br>unexplored.|
|Passive Sensors|0|When pinging, reveals all ships in this system.|



## **7. Combat** 

### **7.1 Forces** 

Add all allied forces together on each side (Aliens, Pirates, Colonial Detachments, Merchant ships, Faction Fleets). They fire together using the weapons below. 

- **Pirate ship:** Destroyer, 10 Hull Space: 1 Torpedo, 1 Shields +6, 1 Warp Drive. 

- **Merchant ship:** Battleship, 18 Hull Space: 1 Laser, 1 Warp Drive, 3 Cargo. 

- **Alien ships:** a random assortment based on the civilization (Section 11). 

- **Colonial Detachments (ground-to-space):** fire one Railgun per turn. An attacker who lands a Colonial Detachment equal to or greater than the colony's Colonial Detachment level silences the Railgun for that space battle. Otherwise the Railgun cannot be defeated and the Colony cannot be acquired. 

### **7.2 Combat Sequence** 

1. **Torpedoes fire first:** 1d6 per torpedo module. 

2. **Lasers check to intercept** torpedoes (hit on 5 or 6). A Launch Fighter also rolls here. 

3. **Lasers and Railguns deal damage:** 1d6 per module. Lasers use their intercept roll as their damage roll. 

4. **Shields absorb damage.** Any excess damage goes to the Hull and **must be applied to non-drive systems first** . 

### **7.3 Damage to Modules** 

- Damage can be spread among multiple modules. 

- A module that takes damage equal to its Hull Points is **damaged and inoperable** : 

   - Cargo carried is destroyed. 

   - Colonial Detachments are destroyed. 

   - Weapons cannot fire. 

   - Shields are destroyed for future combats. 

   - Crew Member effects do not work. 

   - Active Sensors only do Passive Sensing. 

- **[OPEN]** When a ship counts as destroyed, and what happens then. From the notes: the player buys a new ship with Wealth ("how you buy a new ship if your ship dies"). Suggested default: the ship is removed, the player returns to the homeworld with a new base ship paid for with Wealth, and lost Cargo is destroyed. 

### **7.4 Maneuvers (ideas, not yet rules) [OPEN]** 

The notes list ideas for tactical maneuvers: turn off all systems, jump behind the enemy, and turn fast to attack first. Do not implement until the designer defines them. 

## **8. System Cards** 

When a system is revealed it is one of the following. 

### **8.1 Alien Civilization (Dead or Alive)** 

- **Alive:** gives missions and can be negotiated with. 

- **Dead:** can be explored deeper, but exploring deeper costs 1 turn of movement. 

### **8.2 Habitable World** 

- Can be colonized using a Colonist module. 

- A Colony can refit your ship wholesale. Refitted modules come fully stocked and repaired, except Cargo. 

### **8.3 Mining Operation** 

- Cargo can be collected here and deposited at another Mining Operation. 

### **8.4 Special Systems** 

a. **Black Hole:** if you have the Ace Pilot, you can move 1 extra space when using this system to move. 

b. **Ancient Gateway:** allows Gate Drive in this system. 

c. **Supernova:** a supernova is about to detonate. If you reveal your location and the system contains anything else, you may **evacuate** it, gaining 2 Wealth for everything in the system. If you evacuate, everything in this system and one adjacent system of your choice is destroyed, unless it has Shields +6. You gain no Wealth for Cargo destroyed this way, and no Renown. If you do not evacuate, the Supernova detonates on the next player who is revealed in this system unless they have Shields +3 or an "Advanced Destroyer" **[OPEN]** (undefined). 

d. **Nebula:** if someone's scan would reveal you while you are flying dark, you may choose to remain hidden. 

e. **Asteroid Belt:** if a space battle occurs here and you are the only player who knew about this location before this turn, you get **+1 to all your damage** and your opponents get **-1** (this includes aliens, pirates, merchants and so on). The location is then revealed to all players because it "becomes legend." 

f. **Colossal Space Battle:** two sides are fighting. Choose a side or fight them all. One side is the faction fleet of one other player and the other side is the faction fleet of a different player. [OPEN] The notes use the players to your left and right, which assumes a seating order that simultaneous play does not have. Suggested default: choose the two players at random. You cannot scan their fleets until you choose a side. Both sides are joined by 1 normal Pirate ship and 1 Merchant ship. [OPEN] With 2 or 3 players there may be no distinct player on one side. Suggested default: use the opponent's fleet for both sides, or an alien fleet for the missing side. 

## **9. Spawning Pirates and Merchants** 

- **Pirates** spawn when you encounter a habitable world that has been colonized, or when you colonize a habitable world. They spawn on the direct route from the homeworld to the Colony (even if the Colony is not colonized), closest to the Colony and moving inward as space allows. 

- **Merchants** spawn when you encounter a Mining Operation. Only **1 Merchant ship** exists at a time per the spawn rule: it spawns at the closest point to the Mining Operation between a Mining Operation and a Homeworld, unless one already exists. 

- Pirates and Merchants **do not move** from the position where they appear. 

- Spawning happens in the Upkeep Phase. 

- **[OPEN]** Whether the "1 Merchant at a time" limit is global or per Mining Operation. Suggested default: global. 

## **10. Player Civilizations** 

Each player chooses one civilization at setup, and several players may choose the same one; every player has their own homeworld. The civilization sets the player's starting region (see the map in Section 2), special ability, mission and starting-ship table. Each player picks one square of their starting region for their homeworld. Homeworlds may share a square, because each player has their own map layer (Section 2). [OPEN] Whether the homeworld square is chosen secretly, and whether the ship starts on the homeworld. Suggested default: chosen secretly and simultaneously at setup, and the ship starts there. Each homeworld's **Faction Scale** acts as its defense value and is **2 x (number of colonies) + 8 if a civilization has been completely conquered** . Each civilization has a unique ability and a starting mission. Homeworld renown is 8. 

**Starting ships:** designed at game start, determined by a roll against the "Difficulty" tables below. **[OPEN]** What the roll is (suggested default: d6 plus modifiers or a roll-under on a 15-sided scale; the notes list thresholds of <6, <11, <16, which suggest a 1d15 or a 3d6 roll, to be confirmed). 

### **10.1 Terra (Blue), Nice Homeworld, diplomacy focus** 

- **Starting location:** squares C3, B4, C4, D4 and C5 (see the map in Section 2). 

- **Special ability:** whenever you complete a mission with an alien civilization, you may move one additional space next turn. 

- **Mission, Corporate Control:** a Mining Outpost can be colonized with a Colony module. This causes a **rebellion** to spawn in 2 turns on that outpost. You choose to let the rebellion win and gain an additional Cargo whenever you collect from that outpost, or side with the Corporation and gain 1 Renown. A rebellion happens again in 2 turns. All ships in this location are hit with a ping when a rebellion occurs. Rebels have a Ground-to-Space weapon of Level X Colonial Detachment, where X = the number of rebellions this game. 

- **Starting ship (Difficulty roll):** under 6: Destroyer. Under 11: Destroyer + Ground-to-Space (Level 3). Under 16: Battleship + Ground-to-Space (Level 4). 

### **10.2 Krypton (Red), Shattered Homeworld (starts as a colony)** 

- **Starting location:** squares B2, A3, B3, C3 and B4 (see the map in Section 2). 

- **Special ability:** Warp Drive has 0 Hull Space cost. 

- **Mission, The Codex:** on an alien location of The Devolved, Peaceful or Aggressive, you may spend 1 turn collecting genetic samples (collected with Distinguished Diplomat, Maverick Archeologist and so on **[OPEN]** full list). On a colony world you may also collect samples with a Veteran Warrior and Colonial Detachment. With **6 genetic samples** , when entering a system containing another player's Homeworld, you may turn it into your new Krypton, **permanently destroying** their homeworld. 

- **Starting ship (Difficulty roll):** under 6: Ground-to-Space (Level 1). Under 13: Destroyer + Groundto-Space (Level 3). **[OPEN]** The notes list only two tiers for Krypton. 

### **10.3 Draenor (Orange), Decent Homeworld, conquest focus** 

- **Starting location:** squares C1, B2, C2, D2 and C3 (see the map in Section 2). 

- **Special ability:** whenever you conquer a system, you may use its habitable planet or alien civilization to replenish Colonial Detachments or refit the ship for 1 less Wealth. 

- **Mission, Revolt on Draenor:** the leadership splits. A Dreadnought spawns on the Draenor homeworld with **[OPEN]** (loadout blank). Every turn the Rebellion exists you lose 1 Renown. Defeating it **[OPEN]** (reward blank). 

- **Starting ship (Difficulty roll):** under 6: Destroyer. Under 11: Battleship. Under 16: Dreadnought. 

### **10.4 Necrontyr (Green), Decent Homeworld, knowledge of ancient civilizations** 

- **Starting location:** squares D2, C3, D3, E3 and D4 (see the map in Section 2). 

- **Special ability:** you may hide your homeworld by claiming any alien civilization as a cover story. If another player fights it, your true defenses are revealed. If they negotiate with the discovered faction, they pay those bonuses to you. 

- **Mission, Go to the Dagobah System: [OPEN]** not defined. 

- **Starting ship (Difficulty roll):** under 6: nothing (on scanners you may state whatever you are posing as). Under 11: Ground-to-Space (Level 2). Under 16: Dreadnought + Ground-to-Space (Level 2). 

## **11. Alien Civilizations** 

Alien civilizations give Breakthroughs and missions. Each is Dead or Alive. 

### **11.1 Dead Civilizations** 

**The Ancients:** gain 1 Breakthrough and lose 1 movement next turn. 

**The Fallen:** you may "Push the Button" to activate the Automatic Defence System and start combat. It has 1 Nano Swarm, 2 Cargo and 1 Shields +6, Hull Space 14. If you defeat it, you may immediately refit your ship with a Nano Swarm weapon. 

- **Nano Swarm (cost 4):** you may spend Cargo to amplify it. 1 Cargo: 2d6 x 2. 2 Cargo: 3d6 x 3. 3 Cargo: 4d6 x 4, and so on. With no Cargo spent it deals 1d6. 

**The Devolved:** what you find depends on your crew. You need at least 1 Colonial Detachment ("colony habs"). 

|Crew aboard|Benefit|
|---|---|
|Distinguished Diplomat / Veteran Warrior|Set up a colony immediately without using a<br>Colonial Detachment.|
|Ace Pilot|While within 2 spaces of this system, your<br>launched fighters only die to Lasers on a 6.|
|Pirate Captain|A Pirate ship may spawn here once per game at<br>any point.|
|Befriended Alien|Replenish empty Colonial Detachments here.|
|Wealthy Merchant|Set up a Mining Outpost here. If another exists, 2<br>Cargo can be collected instead of 1.|
|Maverick Archeologist|The next alien location does not roll Alive or Dead:<br>you choose.|



### **11.2 Alive Civilizations** 

Common to all alive civilizations: **"Conquer Civilization"** gives the conqueror the civilization's missions exclusively (see each), and each conquered world gains the conqueror's Faction Scale value or keeps its own defense loadout (conqueror's choice). 

#### **Aggressive** 

- _Enter effect:_ you must fight a Defence Fleet of 2 Destroyers (and "get this man a shield" per the notes, meaning the fleet carries shields), or retreat, after which you need 2 Missions to gain this faction's allegiance. 

- _Missions:_ **Military Power:** if you destroy 4 ships after encountering this civilization, gain 1 Renown. If you have completed 1 Mission and destroyed one Player ship, this civilization serves your faction. 

- _Conquer:_ they join you and no one else can complete their missions. Win a battle on one of their worlds to gain their homeworld location (abstract, like Ghosts of Creuss: their homeworld is adjacent to all their worlds). Conquering the homeworld conquers the civilization. 

- _Defense:_ each planet: 2 Destroyers (1 Torpedo, 1 Railgun, 1 Laser each). Homeworld: 1 Battleship (2 Torpedo, 2 Railgun, 1 Laser). 

#### **Peaceful** 

- _Enter effect:_ if you do not attack, they give you 1 Cargo for 1 Colonial Detachment. 

- _Missions (each may be completed once per turn):_ **Sell Advanced Technology:** spend 1 Breakthrough, gain 1 Renown. **Trade Deal:** spend 3 Cargo, gain 1 Renown and 9 Wealth. If you have completed both and another civilization has joined you at least once, this civilization serves your faction. 

- _Conquer:_ only the worlds you conquer join you. Others can still complete their missions, even if you conquered them violently, unless you peacefully annexed them. Win a battle on one of their worlds. 

- _Defense:_ Ground-to-Space Weapon (Level 1) on the planet, defeated only by a Colonial Detachment of 1 or more. 

#### **Technological** 

- _Enter effect (scan by Hull Space):_ 

   - Destroyer (<6 per notes): tractor beam. Pay 2 Wealth or be detained a turn. With the Destroyer breakthrough you may escape to an adjacent system. 

   - Battleship (<10): you receive the Galactic Terror mission. 

   - Dreadnought (<15): gifted 2 Cargo or 1 Wealth, and receive Galactic Terror. 

   - Super Dreadnought (15+): if you do not attack, gifted 1 Breakthrough and 2 Wealth, and receive Galactic Terror. 

   - **[OPEN]** These thresholds do not match the hull sizes (10/18/24). Re-map them to the new hull sizes. 

- _Missions:_ **Buy Scientist:** spend 5 Wealth, gain 1 Breakthrough. **Buy Tech:** spend 3 Cargo, gain 1 Alien Technology and instantly refit it onto your ship (repeatable). **Galactic Terror:** the next Special Location you find will be the Star Eater; if you destroy it, gain 3 Renown. **Unlock Gateway:** spend 2 Breakthroughs to create 1 Gateway in this system or an adjacent system that only you can use. If you complete 3 different Missions or Galactic Terror, this civilization serves you. 

- _Alien technologies:_ **Adamantium Armor (2):** Railguns roll 1d6-2 against you, increased by -2 for each additional Adamantium Armor. **Virus Bomb (2):** deals damage to Crew Members, bypassing shields, and prevents the Veteran Warrior from silencing ground-to-space weapons; excess damage goes to the hull as chosen by the defender. 

- _Conquer:_ as Aggressive. Win a battle on one of their worlds, gain their abstract homeworld, and conquering the homeworld conquers the civilization. 

- _Defense:_ planet: Battleship (1 Adamantium Armor, 1 Laser, 1 Virus Bomb, Shields +13, Warp Drive). Homeworld: Dreadnought + Ground-to-Space (Level 3) (2 Adamantium Armor, Shields +13, 1 Virus Bomb, 1 Railgun, 1 Ace Pilot, 1 Warp Drive). 

## **12. The Star Eater (Boss)** 

Spawned by the Technological alien "Galactic Terror" mission (the next Special Location becomes the Star Eater). Renown value 7; destroying it after Galactic Terror also gives 3 Renown. Total health **50 [OPEN]** (inferred from the phase thresholds). 

#### **Phases and attacks (interpretation of the notes; confirm with the designer):** 

|Hull Points|Phase|Behavior|
|---|---|---|
|50 to 25|1 and 2: Approach and|**Launch the Swarm:**fires first, targeted attack that|
||Skirmish|bypasses Shields, 1d6 damage (or 6 minus Colonial|
|||Detachment, plus 1 for Veteran Warrior,ifyou have|



|Hull Points|Phase|Behavior|
|---|---|---|
|||a Veteran Warrior or a Befriended Devolved Alien).<br>Also: High-energy Laser every first turn (+2 damage<br>to hull) and a Torpedo every second turn (shot<br>down on 5 or higher).|
|25 to 10|3: Finish / Trench Run|**Crunch:**deals double damage to shields (reduced by<br>Adamantium Armor; reduced further by Befriended<br>Fallen Alien). Spawns a**neutrino field**that deals<br>2/3/4 (by ship size) damage per turn, increasing by 1<br>each turn, and**halves all damage taken**by the Star<br>Eater.|
|10 to 0|Final|**Star Consumption:**your drive (unless Ancient<br>Gatecrasher) is consumed and deals damage to your<br>ship: Warp Drive 4d6, Gate Drive 3d6. If this is<br>lethal, the whole system goes Supernova (see 8.4c).<br>The Star Eater regenerates to full health.|



- **Phase conditions:** Approach: move toward the Star Eater for 2 turns. Skirmish: deal 30 damage. Finish / Trench Run: enter the Star Eater's mouth (move toward it for 2 turns) and land an attack on it. **[OPEN]** These conflict with the health thresholds above. 

- **Boredom rule:** after 2 rounds of combat the Star Eater moves to the next system. You may focus all power on engines to keep up (fire with only 1 weapon system) or fire all weapons and take -1 movement next turn. 

- **Threat to civilizations:** if the Star Eater spawns next to a Technological Location, it takes 2 turns to reach that civilization's Homeworld. If it reaches it, the civilization is wiped out, and every Technological Location the players know about disappears and becomes empty space. 

## **13. Space and Hidden-Information Rules (Summary)** 

- Players choose between flying dark and pinging each move. Pinging broadcasts your square to every player, explores it on your own map layer, and shows only you what every layer has explored at that square, and reveals all ships in that square to you (Section 2). 

- Scans reveal ships according to Sensor type (6.7) and are blocked by a Nebula if the hidden player chooses. 

- Revealing yourself is required to evacuate a Supernova and to claim some benefits. 

- **Implementation requirement:** the build must track per-player knowledge (a separate map layer for each player, plus which ships a player knows about). 

## **14. Suggested Technical Requirements** 

**[OPEN]** The platform is not specified. Suggested default: a browser-based hot-seat or online multiplayer prototype supporting 2 to 4 players, because hidden information per player is central. 

- Data-driven design: all cards, modules and tables defined in JSON or a spreadsheet. 

- A rules engine that is separate from the UI, so numbers can be changed without code changes. 

- Per-player fog-of-war and knowledge tracking. 

- A combat resolver that follows the sequence in 7.2, with a visible dice log. 

- A balance-test mode that can simulate many combats (for example Laser-versus-Torpedo matchups) to support the designer's balance work. 

## **15. Open Questions** 

### **15.1 Rules gaps and contradictions to resolve** 

1. **Tiebreaker if several players reach 10 Renown in the same turn, and expecte** d game length. 

2. **Simultaneous play:** how deals and fight choices work, combat with several player and enemy ships in one square, whether combat against enemy ships is mandatory, and resolving simultaneous actions on the same target (Section 4). 

3. **Map layout** and adjacency, including whether diagonals are adjacent and what is shared between map layers. 

4. **Total damage a ship can take:** how Hull Space and Hull Points translate into the damage a ship can take (see 6.1). 

5. **Starting ship roll** that produces the <6 / <11 / <16 thresholds. 

6. **Ship destruction** and rebuy rules. 

7. **Overlapping upgrade costs** (hull-type upgrade versus "upgrading a ship type"). 

8. **Missing tiers:** Shields +3, Shields +13, "Advanced Destroyer." 

9. **Technological scan thresholds** do not match hull sizes. 

10. **Star Eater** phase thresholds versus phase conditions, and its total health. 

11. **Blank content:** Draenor mission loadout and reward, Necrontyr mission, Star Eater Skirmish attack, Krypton third difficulty tier. 

12. **Befriended Devolved / Aggressive** crew: keep or cut? 

13. **Ace Pilot fighter:** damaged on a Laser roll of 4+, but made to die only on a 6 near Devolved systems. 

14. **Devolved Boarding Party** damage formula. 

15. **Renown of player ships** for the "higher renown" rule. 

16. **Merchant limit:** global or per Mining Operation. 

17. **Maneuvers** (turn off all systems, jump behind them, turn to attack first): define or cut. 

### **15.2 Recommended build order** 

1. Data tables and the combat resolver (Sections 6 and 7). 

2. Map, system cards and the movement and ping/dark loop (Sections 4 and 8). 

3. Economy: Wealth, Renown, Cargo, colonies and spawns (Sections 5 and 9). 

4. Player civilizations and alien civilizations (Sections 10 and 11). 

5. Star Eater boss (Section 12). 

6. Balance simulator and tuning (Section 14). 

