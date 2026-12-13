class_name OneDriveSpec
extends BuildSpec
## Rules 6.2: drives are "only 1 equipped". A ship may go without a drive;
## two or more are rejected.


func check(_config: GameConfig, proposal: BuildProposal) -> SpecResult:
	var drives := 0
	for m in proposal.modules:
		if m.kind == &"drive":
			drives += 1
	if drives > 1:
		return SpecResult.fail("Only one drive can be equipped (the build has %d)." % drives)
	return SpecResult.ok()
