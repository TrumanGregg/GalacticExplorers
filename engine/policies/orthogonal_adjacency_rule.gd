class_name OrthogonalAdjacencyRule
extends AdjacencyRule
## The doc's current rule: only the top, bottom, left and right squares are
## adjacent (rules §2, "[OPEN] Diagonal ... For now they do not").


func _is_adjacent(a: Vector2i, b: Vector2i) -> bool:
	return absi(a.x - b.x) + absi(a.y - b.y) == 1
