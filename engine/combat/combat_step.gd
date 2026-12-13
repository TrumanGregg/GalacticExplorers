class_name CombatStep
extends RefCounted
## One ordered stage of the combat sequence (rules 7.2). Each step reads
## and updates the shared CombatContext and appends events; the pipeline
## runs the steps in rules order.
##
## Steps must be deterministic: every roll goes through ctx.rng and every
## roll is recorded in an event (design doc 4.10), so the event log is a
## complete replay.


func run(_ctx: CombatContext) -> void:
	pass
