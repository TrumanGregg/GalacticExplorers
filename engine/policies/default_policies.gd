class_name DefaultPolicies
extends RefCounted
## The doc's suggested defaults for every [OPEN] rule this project has.
## Swap individual policies here (or in a test) to explore alternate rules;
## no other code changes.


var adjacency: AdjacencyRule
var layer_ownership: LayerOwnershipRule


func _init() -> void:
	adjacency = OrthogonalAdjacencyRule.new()
	layer_ownership = LayerOwnershipRule.new()
