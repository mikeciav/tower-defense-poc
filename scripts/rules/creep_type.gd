class_name CreepType
extends RefCounted

var hp: int
var speed: float  # tiles per second
var armor: int  # extra armor on top of the wave's, at every wave
var bounty: int  # coins for killing one


func _init(starting_hp: int, tiles_per_second: float, extra_armor: int = 0, kill_bounty: int = 1) -> void:
	hp = starting_hp
	speed = tiles_per_second
	armor = extra_armor
	bounty = kill_bounty
