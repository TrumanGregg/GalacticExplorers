class_name PassCommand
extends Command
## Declares "take no action this phase". Phases that allow passing (all of
## them, per the rules) accept it; it is used from Step 5 onward.


func _init(pid: int) -> void:
	super(pid, &"pass")


static func from_dict(d: Dictionary) -> PassCommand:
	return PassCommand.new(int(d["player_id"]))
