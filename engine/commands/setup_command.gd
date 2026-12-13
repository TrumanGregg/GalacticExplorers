class_name SetupCommand
extends Command
## Setup choice: player civilization + homeworld square. The ship design part
## joins this command in Step 2, when hulls and modules exist.


var civ: StringName
var homeworld_square: Vector2i


func _init(pid: int, chosen_civ: StringName, homeworld: Vector2i) -> void:
	super(pid, &"setup")
	civ = chosen_civ
	homeworld_square = homeworld


func to_dict() -> Dictionary:
	var d := super.to_dict()
	d["civ"] = String(civ)
	d["square"] = JsonUtil.encode_value(homeworld_square)
	return d


static func from_dict(d: Dictionary) -> SetupCommand:
	return SetupCommand.new(
		int(d["player_id"]),
		StringName(d["civ"]),
		JsonUtil.decode_value(d["square"])
	)
