class_name MiningOperationBehavior
extends SystemCardBehavior
## §8.3: cargo can be collected here and deposited at another Mining
## Operation (the cargo action lands in Phase 6).


func allows_cargo_exchange() -> bool:
	return true
