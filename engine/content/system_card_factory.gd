class_name SystemCardFactory
extends RefCounted
## The engine-owned system card deck (rules §8): a seeded, shuffled list.
##
## Every player's map layer is explored by drawing from this one shared
## deck, so the same square can hold different systems on different layers
## (rules §2). The card drawn for a square is private to the exploring
## player until a ping reveals it.
##
## When the deck runs out it is reshuffled — the doc gives no deck size and
## no reshuffle rule, so this is a judgment call (see SystemCardData for the
## default composition).


var rng: GameRng
var _deck: Array[StringName] = []


func _init(rng: GameRng, deck: Array[StringName]) -> void:
	self.rng = rng
	_reshuffle(deck)


## Draw the next card for a square explored by player `explorer_id`.
func draw(state: GameState, explorer_id: int) -> SystemCard:
	if _deck.is_empty():
		_reshuffle(SystemCardData.deck_entries())
	var kind: StringName = _deck.pop_back()
	return _build(kind, state, explorer_id)


func deck_size() -> int:
	return _deck.size()


func _reshuffle(entries: Array[StringName]) -> void:
	_deck = (rng.shuffle(entries) as Array) as Array[StringName]


func _build(kind: StringName, state: GameState, explorer_id: int) -> SystemCard:
	var card := SystemCard.new(kind)
	match kind:
		&"alien_civilization":
			var cfg: Dictionary = SystemCardData.config_for(kind)
			var alive_weight := int(cfg.get("alive_weight", 1))
			var dead_weight := int(cfg.get("dead_weight", 1))
			card.data["alive"] = rng.roll(alive_weight + dead_weight) <= alive_weight
		&"colossal_space_battle":
			# Two OTHER players' faction fleets fight here (§8.4f). [OPEN]:
			# the suggested default is to pick them at random; with fewer
			# than 2 other players the single opponent's fleet is used for
			# both sides.
			var others: Array[int] = []
			for pid in state.player_ids():
				if pid != explorer_id:
					others.append(pid)
			var side_a := others[rng.roll(others.size()) - 1] if not others.is_empty() else -1
			var side_b: int = side_a
			if others.size() > 1:
				side_b = others[rng.roll(others.size()) - 1]
				while side_b == side_a:
					side_b = others[rng.roll(others.size()) - 1]
			card.data["side_a"] = side_a
			card.data["side_b"] = side_b
	return card
