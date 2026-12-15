class_name CreepType
extends RefCounted

var hp: int
var speed: float  # tiles per second


func _init(starting_hp: int, tiles_per_second: float) -> void:
	hp = starting_hp
	speed = tiles_per_second
