class_name SharedLayerContentsRule
extends LayerOwnershipRule
## The alternate for the [OPEN] layer-ownership rule: when a square has been
## explored on more than one layer, all players in it interact with the same
## contents (the first-explored layer's card wins).


func system_contents_are_shared() -> bool:
	return true
