class_name BuildSpec
extends RefCounted
## Validates a proposed ship build (hull + module list) and explains a
## failure in plain text the UI can display. The ShipFactory and the ship
## design UI use the same specs, so "legal" means the same in both places.
##
## Specs must be pure: no state mutation, no randomness.


func check(_config: GameConfig, _proposal: BuildProposal) -> SpecResult:
	return SpecResult.ok()
