class_name LayerOwnershipRule
extends RefCounted
## [OPEN] (rules §2): "What is shared between layers when players meet in
## the same square."
##
## The doc's suggested default (this class): ships share one space (one
## position regardless of layers), but each system's contents (system card,
## Pirates, Merchants, colonies, alien civilization) belong to the layer
## where it was explored.
##
## SharedLayerContentsRule is the swappable alternate. Consumed from Phase 5
## (who fights whom in a shared square) and Phase 6 (whose card an action
## applies to).


func system_contents_are_shared() -> bool:
	return false
