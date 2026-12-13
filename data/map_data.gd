class_name MapData
extends RefCounted
## The map (rules §2): 13 squares in a diamond layout, rows of 1-3-5-3-1.
##
## Columns are lettered A to E from the left, rows are numbered 1 to 5 from
## the top, so the top square is C1 and the center square is C3. Positions
## are Vector2i(col, row) with 0-based indices: C3 is (2, 2), C1 is (2, 0).
##
## Square ids (e.g. "C3") are the canonical keys for map layers and event
## payloads: JSON object keys are always strings, and ids are readable in
## logs. Positions stay Vector2i (ships, commands).


const SQUARES := {
	"C1": Vector2i(2, 0),
	"B2": Vector2i(1, 1),
	"C2": Vector2i(2, 1),
	"D2": Vector2i(3, 1),
	"A3": Vector2i(0, 2),
	"B3": Vector2i(1, 2),
	"C3": Vector2i(2, 2),
	"D3": Vector2i(3, 2),
	"E3": Vector2i(4, 2),
	"B4": Vector2i(1, 3),
	"C4": Vector2i(2, 3),
	"D4": Vector2i(3, 3),
	"C5": Vector2i(2, 4),
}

const SQUARE_BY_POSITION := {
	Vector2i(2, 0): "C1",
	Vector2i(1, 1): "B2",
	Vector2i(2, 1): "C2",
	Vector2i(3, 1): "D2",
	Vector2i(0, 2): "A3",
	Vector2i(1, 2): "B3",
	Vector2i(2, 2): "C3",
	Vector2i(3, 2): "D3",
	Vector2i(4, 2): "E3",
	Vector2i(1, 3): "B4",
	Vector2i(2, 3): "C4",
	Vector2i(3, 3): "D4",
	Vector2i(2, 4): "C5",
}

## Starting region per player civilization: a plus shape of 5 squares
## (rules §2 table, restated in §10). C3 belongs to all four regions.
const STARTING_REGIONS := {
	"draenor": ["C1", "B2", "C2", "D2", "C3"],
	"necrontyr": ["D2", "C3", "D3", "E3", "D4"],
	"terra": ["C3", "B4", "C4", "D4", "C5"],
	"krypton": ["B2", "A3", "B3", "C3", "B4"],
}


static func all_square_ids() -> Array[String]:
	var out: Array[String] = []
	for id in SQUARES:
		out.append(id)
	out.sort()
	return out


static func is_square(position: Vector2i) -> bool:
	return SQUARE_BY_POSITION.has(position)


## "" if the position is not a square on the map.
static func square_id(position: Vector2i) -> String:
	return SQUARE_BY_POSITION.get(position, "")


static func position(square: String) -> Vector2i:
	if not SQUARES.has(square):
		push_error("MapData: '%s' is not a square on the map." % square)
		return Vector2i(-1, -1)
	return SQUARES[square]


## The 5-square starting region of a civilization (empty if unknown civ).
static func starting_region(civ: StringName) -> Array[String]:
	var region: Array = STARTING_REGIONS.get(String(civ), [])
	var out: Array[String] = []
	for square in region:
		out.append(square)
	return out
