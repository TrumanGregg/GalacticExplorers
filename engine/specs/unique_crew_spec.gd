class_name UniqueCrewSpec
extends BuildSpec
## Rules 6.6: crew are "only 1 of each type per ship". Each crew module is
## its own type (the Befriended Alien variants are distinct types), so the
## rule is: no crew module id may appear twice in a build.


func check(_config: GameConfig, proposal: BuildProposal) -> SpecResult:
	var seen: Dictionary = {}
	for m in proposal.modules:
		if m.kind != &"crew":
			continue
		if seen.has(m.id):
			return SpecResult.fail("Duplicate crew: only one %s per ship." % m.display_name)
		seen[m.id] = true
	return SpecResult.ok()
