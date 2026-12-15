class_name TowerLevel
extends RefCounted

var cost: int  # to build (level 1) or to upgrade to this level
var damage: int
var cooldown: float  # seconds between shots


func _init(level_cost: int, level_damage: int, seconds_between_shots: float) -> void:
	cost = level_cost
	damage = level_damage
	cooldown = seconds_between_shots
