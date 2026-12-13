class_name BuildProposal
extends RefCounted
## A proposed ship build: one hull type plus a list of module types
## (repeats allowed — a Merchant ship carries 3 Cargo modules).
## Validated by the build specs; holds no runtime state.


var hull: HullData
var modules: Array[ModuleData] = []


func _init(hull_data: HullData, module_list: Array[ModuleData] = []) -> void:
	hull = hull_data
	modules = module_list
