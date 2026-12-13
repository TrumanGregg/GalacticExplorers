class_name NebulaBehavior
extends SystemCardBehavior
## §8.4d: if a scan would reveal you while flying dark in a Nebula, you may
## choose to remain hidden.


func may_stay_hidden_from_scan() -> bool:
	return true
