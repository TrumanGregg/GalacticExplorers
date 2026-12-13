class_name CommandRegistry
extends RefCounted
## Maps command type -> script. Adding a new command is one line here.
## Preloads keep scripts from depending on each other (no circular refs).


const COMMANDS := {
	&"setup": preload("res://engine/commands/setup_command.gd"),
	&"pass": preload("res://engine/commands/pass_command.gd"),
	&"move": preload("res://engine/commands/move_command.gd"),
}


static func build(d: Dictionary) -> Command:
	var script: GDScript = COMMANDS[StringName(d["type"])]
	return script.from_dict(d)
