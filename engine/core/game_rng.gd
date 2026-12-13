class_name GameRng
extends RefCounted
## Seeded, injectable random source. All rules code rolls through this only.
## The seed is recorded in the game log so replays are deterministic.

var _rng := RandomNumberGenerator.new()

func _init(seed_value: int = 0) -> void:
	_rng.seed = seed_value

func roll(sides: int = 6) -> int:
	return _rng.randi_range(1, sides)

func roll_n(count: int, sides: int = 6) -> Array[int]:
	var out: Array[int] = []
	for i in count:
		out.append(roll(sides))
	return out

func pick(arr: Array) -> Variant:
	return arr[_rng.randi() % arr.size()]

func shuffle(arr: Array) -> Array:
	var a: Array = arr.duplicate()
	for i in range(a.size() - 1, 0, -1):
		var j := _rng.randi() % (i + 1)
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp
	return a

func get_state() -> int:
	return _rng.state

func set_state(value: int) -> void:
	_rng.state = value


## Scripted source for tests: returns canned values in order.
class ScriptedRng extends GameRng:
	var _values: Array[int]

	func _init(values: Array[int]) -> void:
		_values = values.duplicate()

	func roll(_sides: int = 6) -> int:
		if _values.is_empty():
			return 1
		return _values.pop_front()
