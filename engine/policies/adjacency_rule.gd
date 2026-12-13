class_name AdjacencyRule
extends RefCounted
## [OPEN] (rules §2): "Diagonal squares could optionally count as adjacent.
## For now they do not."
##
## The doc's suggested default is OrthogonalAdjacencyRule;
## DiagonalAdjacencyRule is the swappable alternate. Pure: reads only the
## static map, never game state.


func is_adjacent(a: String, b: String) -> bool:
	if not (MapData.is_square(MapData.position(a)) and MapData.is_square(MapData.position(b))):
		return false
	return _is_adjacent(MapData.position(a), MapData.position(b))


## Neighbors of a square, sorted for deterministic iteration.
func neighbors(square: String) -> Array[String]:
	var out: Array[String] = []
	for other in MapData.all_square_ids():
		if other != square and is_adjacent(square, other):
			out.append(other)
	out.sort()
	return out


func _is_adjacent(_a: Vector2i, _b: Vector2i) -> bool:
	return false
