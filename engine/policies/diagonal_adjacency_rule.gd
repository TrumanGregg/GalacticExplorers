class_name DiagonalAdjacencyRule
extends AdjacencyRule
## The [OPEN] alternate (rules §2): diagonal squares count as adjacent too
## (eight-way movement).


func _is_adjacent(a: Vector2i, b: Vector2i) -> bool:
	return maxi(absi(a.x - b.x), absi(a.y - b.y)) == 1
