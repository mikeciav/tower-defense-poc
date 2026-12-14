class_name Creep
extends RefCounted

var type: String  # a key in GameConfig.creep_types
var hp: int
var speed: float
var distance: float = 0.0  # tiles walked along the route


func _init(type_name: String, stats: CreepType) -> void:
	type = type_name
	hp = stats.hp
	speed = stats.speed
