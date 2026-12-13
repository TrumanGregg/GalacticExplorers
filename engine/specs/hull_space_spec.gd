class_name HullSpaceSpec
extends BuildSpec
## Rules 6.1: each module uses Hull Space (its "Cost"); the build's total
## must fit in the hull. Under the gametest flag the hull space is doubled
## while module costs stay the same (balance doc, Section 1).


func check(config: GameConfig, proposal: BuildProposal) -> SpecResult:
	var used := 0
	for m in proposal.modules:
		used += m.hull_points
	var space := proposal.hull.effective_space(config)
	if used > space:
		return SpecResult.fail("Not enough Hull Space: the build uses %d of %d." % [used, space])
	return SpecResult.ok()
