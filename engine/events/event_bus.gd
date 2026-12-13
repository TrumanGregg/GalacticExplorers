class_name EventBus
extends RefCounted
## Observer side of the engine. Missions, crew abilities, spawn rules and the
## win check subscribe to event types here.
##
## One bus per game instance (never an autoload), so simulations running many
## games in one process do not share subscriptions.
##
## Handlers must not mutate GameState directly: a handler that needs to change
## state emits new events, which go through the reducer.


var _subs: Dictionary = {}  # StringName -> Array[Callable]


func subscribe(event_type: StringName, handler: Callable) -> void:
	_subs.get_or_add(event_type, []).append(handler)


func unsubscribe(event_type: StringName, handler: Callable) -> void:
	if _subs.has(event_type):
		_subs[event_type].erase(handler)


func publish(ev: GameEvent) -> void:
	for handler in _subs.get(ev.type, []):
		handler.call(ev)
