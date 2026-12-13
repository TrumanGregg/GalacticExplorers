class_name SystemCard
extends RefCounted
## One explored system: a kind plus kind-specific data (JSON-safe).
##
## Immutable after it is drawn: the reducer and the Projection share card
## references between the live state and per-player views, so behaviors must
## never mutate a card.


var kind: StringName
var data: Dictionary = {}


func _init(card_kind: StringName) -> void:
	kind = card_kind


func to_dict() -> Dictionary:
	var d := {"kind": String(kind)}
	d["data"] = JsonUtil.encode_value(data.duplicate(true))
	return d


static func from_dict(d: Dictionary) -> SystemCard:
	var card := SystemCard.new(StringName(d["kind"]))
	card.data = JsonUtil.decode_value(d.get("data", {}))
	return card
