class_name Spec
extends RefCounted
## Validates a command against the current game and explains why it fails.
## The UI uses the same specs to grey out illegal choices, so "legal" means
## the same thing in both places.
##
## Specs must be pure: no state mutation, no randomness.


func check(_ctx: EngineContext, _cmd: Command) -> SpecResult:
	return SpecResult.ok()
