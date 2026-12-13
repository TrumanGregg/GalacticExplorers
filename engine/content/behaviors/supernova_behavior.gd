class_name SupernovaBehavior
extends SystemCardBehavior
## §8.4c: a supernova is about to detonate. You may evacuate and gain Wealth
## for everything in the system, or it detonates on the next revealed ship
## unless that ship has enough shields.


func evacuation_wealth_per_item() -> int:
	var cfg: Dictionary = SystemCardData.config_for(card.kind)
	return int(cfg.get("evacuation_wealth_per_item", 2))


func shields_to_survive_detonation() -> int:
	var cfg: Dictionary = SystemCardData.config_for(card.kind)
	return int(cfg.get("shields_to_survive_detonation", 3))
