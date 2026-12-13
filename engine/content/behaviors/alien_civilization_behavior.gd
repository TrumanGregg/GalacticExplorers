class_name AlienCivilizationBehavior
extends SystemCardBehavior
## §8.1. Alive: gives missions and can be negotiated with. Dead: can be
## explored deeper, but exploring deeper costs 1 turn of movement.
## `data["alive"]` is set when the card is drawn.


func is_alive() -> bool:
	return bool(card.data.get("alive", false))


func deeper_exploration_costs_movement() -> bool:
	return not is_alive()
