class_name ShipFactory
extends RefCounted
## Builds ships from the shared data Resources. A build is one hull type
## plus module types; the build specs decide whether it is legal and say
## why not, in plain text the UI can show. The factory never mutates the
## Resources it reads — runtime state lives on the Ship it returns.


var catalog: ModuleCatalog
var config: GameConfig
var specs: Array[BuildSpec] = []
var next_ship_id: int = 1


func _init(catalog_data: ModuleCatalog, game_config: GameConfig) -> void:
	catalog = catalog_data
	config = game_config
	# New composition rules are added by extending this list.
	specs = [HullSpaceSpec.new(), OneDriveSpec.new(), UniqueCrewSpec.new()]


## Validates a proposal; the reason is plain text for the UI.
func validate(proposal: BuildProposal) -> SpecResult:
	for s in specs:
		var r := s.check(config, proposal)
		if not r.is_ok:
			return r
	return SpecResult.ok()


## Resolves ids to shared Resources, returns the proposal (null if any id
## is unknown) so callers can validate without building.
func proposal_from_ids(hull_id: StringName, module_ids: Array[StringName]) -> BuildProposal:
	var hull := catalog.get_hull(hull_id)
	if hull == null:
		return null
	var proposal := BuildProposal.new(hull)
	for mid in module_ids:
		var m := catalog.get_module(mid)
		if m == null:
			return null
		proposal.modules.append(m)
	return proposal


## Builds a legal ship, or null (with a push_error) when a hull/module id is
## unknown or the specs reject the build.
func build(owner_id: int, hull_id: StringName, module_ids: Array[StringName], at: Vector2i) -> Ship:
	var proposal := proposal_from_ids(hull_id, module_ids)
	if proposal == null:
		push_error("ShipFactory: unknown hull or module id in the build.")
		return null
	var result := validate(proposal)
	if not result.is_ok:
		push_error("ShipFactory: build rejected: %s" % result.reason)
		return null
	var ship := Ship.new(next_ship_id, owner_id, at)
	next_ship_id += 1
	ship.hull = proposal.hull
	for m in proposal.modules:
		ship.modules.append(ModuleInstance.new(m))
	return ship
