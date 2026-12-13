class_name HomeworldBehavior
extends SystemCardBehavior
## A player's homeworld (rules §10): Faction Scale defense value, renown 8,
## the only place Colonial Detachments are replenished and destroyed ships
## are rebought. `data["civ"]` is the owner's civilization.


func owner_civ() -> StringName:
	return StringName(card.data.get("civ", ""))
