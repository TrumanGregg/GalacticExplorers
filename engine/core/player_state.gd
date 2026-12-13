class_name PlayerState
extends RefCounted
## One player's persistent state. Everything a player owns or tracks.
##
## All numbers are integers (rules use no floats). Starting amounts are 0
## for now; the tuning table lands in Step 6 when the economy is built.


var player_id: int
var name: String
## Chosen player civilization id (Terra/Krypton/Draenor/Necrontyr).
var civ: StringName = &""
var wealth: int = 0
var renown: int = 0
var breakthrus: int = 0
## Square of this player's homeworld (secret per the rules doc default).
var homeworld_square: Vector2i = Vector2i(-1, -1)
## This player's map layer (rules §2): square id ("C3") -> the SystemCards
## explored there. One entry per explored area; "explore deeper" appends.
var map_layer: Dictionary = {}
## What this player has seen on OTHER players' layers via pings:
## player_id -> {square id -> SystemCard}.
var other_layer_views: Dictionary = {}
## What this player knows about ship positions: ship_id -> square. Filled by
## own broadcasts, pings and the setup of one's own ship.
var known_ships: Dictionary = {}
var is_set_up: bool = false
var is_alive: bool = true


func _init(id: int, player_name: String = "") -> void:
	player_id = id
	name = player_name
