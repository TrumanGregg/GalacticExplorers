class_name AsteroidBeltBehavior
extends SystemCardBehavior
## §8.4e: if a space battle happens here and you are the only player who
## knew about the system before this turn, +1 to all your damage and -1 to
## your opponents. The location is then revealed to all players.


func battle_damage_adjustment(is_known_player: bool) -> int:
	var cfg: Dictionary = SystemCardData.config_for(card.kind)
	if is_known_player:
		return int(cfg.get("attacker_damage_bonus", 1))
	return -int(cfg.get("defender_damage_penalty", 1))
