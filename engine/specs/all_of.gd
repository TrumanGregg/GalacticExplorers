class_name AllOf
extends Spec
## Composite of specs: fails (with the reason) on the first failing spec.


var specs: Array[Spec] = []


func _init(spec_list: Array[Spec] = []) -> void:
	specs = spec_list


func check(ctx: EngineContext, cmd: Command) -> SpecResult:
	for s in specs:
		var r := s.check(ctx, cmd)
		if not r.is_ok:
			return r
	return SpecResult.ok()
