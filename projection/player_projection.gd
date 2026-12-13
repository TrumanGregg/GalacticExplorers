class_name PlayerProjection
extends RefCounted
## The per-player view of the game (rules §2 hidden information).
## (Named PlayerProjection because "Projection" is a Godot built-in type.)
##
## The engine state stays authoritative. A projection is a fresh cloned
## snapshot on every call; it hides what the player has not seen:
##   - other players' map layers (the LayerOwnershipRule default: system
##     contents are per-layer and private);
##   - other players' homeworlds, unless seen on their layer via a ping;
##   - the positions of ships the player has not seen (own ship, broadcasts
##     and pings are what fill `known_ships`).
##
## Hull and module references are shared with the live state (the reducer is
## the only mutator); the snapshot is meant to be read immediately.
##
## `events_for` is the transport filter: only events whose audience includes
## the player (or is empty) are delivered. The Step 4 leak test asserts on
## this.


## The events a player's client should receive from a batch.
static func events_for(player_id: int, events: Array[GameEvent]) -> Array[GameEvent]:
	var out: Array[GameEvent] = []
	for ev in events:
		if ev.is_visible_to(player_id):
			out.append(ev)
	return out


## A snapshot of the state as `player_id` sees it.
static func state_for(state: GameState, player_id: int) -> GameState:
	var out := GameState.new()
	out.round_number = state.round_number
	out.phase_id = state.phase_id
	out.is_over = state.is_over
	out.winner_id = state.winner_id
	var viewer: PlayerState = state.players.get(player_id)
	if viewer == null:
		push_error("Projection: unknown player %d." % player_id)
		return out
	for pid in state.player_ids():
		var p: PlayerState = state.players[pid]
		var view := PlayerState.new(pid, p.name)
		view.civ = p.civ
		view.wealth = p.wealth
		view.renown = p.renown
		view.breakthrus = p.breakthrus
		view.is_set_up = p.is_set_up
		view.is_alive = p.is_alive
		if pid == player_id:
			view.homeworld_square = p.homeworld_square
			view.map_layer = p.map_layer.duplicate(true)
			view.other_layer_views = p.other_layer_views.duplicate(true)
			view.known_ships = p.known_ships.duplicate(true)
		else:
			view.map_layer = {}
			view.other_layer_views = {}
			view.known_ships = {}
			view.homeworld_square = _known_homeworld(viewer, pid)
		out.players[pid] = view
	for sid in state.ships:
		var s: Ship = state.ships[sid]
		var clone := Ship.new(s.id, s.owner_id, _visible_ship_square(viewer, s))
		clone.ship_kind = s.ship_kind
		clone.previous_square = s.previous_square
		clone.hull = s.hull
		clone.modules = s.modules
		out.ships[sid] = clone
	return out


## The other player's homeworld if this player has seen a homeworld card on
## their layer (a cross-layer reveal); otherwise the unknown marker.
static func _known_homeworld(viewer: PlayerState, other: int) -> Vector2i:
	var views: Dictionary = viewer.other_layer_views.get(other, {})
	for square in views:
		var card: SystemCard = views[square]
		if card.kind == &"homeworld":
			return MapData.position(square)
	return Vector2i(-1, -1)


static func _visible_ship_square(viewer: PlayerState, s: Ship) -> Vector2i:
	if s.owner_id == viewer.player_id:
		return s.square
	return viewer.known_ships.get(s.id, Vector2i(-1, -1))
