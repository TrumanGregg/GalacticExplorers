class_name SpecResult
extends RefCounted
## Outcome of a validation. `reason` is plain text for the UI and tests.


var is_ok: bool = true
var reason: String = ""


static func ok() -> SpecResult:
	return SpecResult.new()


static func fail(fail_reason: String) -> SpecResult:
	var r := SpecResult.new()
	r.is_ok = false
	r.reason = fail_reason
	return r
