class_name ColossalSpaceBattleBehavior
extends SystemCardBehavior
## §8.4f: two sides are fighting — the faction fleets of two OTHER players,
## picked at random when the card is drawn. You choose a side or fight both.
## Both sides are joined by preset Pirate and Merchant ships.
## `data["side_a"]` / `data["side_b"]` are player ids (or -1 if none).


func side_a_player() -> int:
	return int(card.data.get("side_a", -1))


func side_b_player() -> int:
	return int(card.data.get("side_b", -1))


func pirates_per_side() -> int:
	var cfg: Dictionary = SystemCardData.config_for(card.kind)
	return int(cfg.get("pirates_per_side", 1))


func merchants_per_side() -> int:
	var cfg: Dictionary = SystemCardData.config_for(card.kind)
	return int(cfg.get("merchants_per_side", 1))
