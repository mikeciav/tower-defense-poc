class_name Creep
extends RefCounted

var type: String  # a key in GameConfig.creep_types
var hp: int
var speed: float
var distance: float = 0.0  # tiles walked along the route

var _max_hp: int


func _init(type_name: String, stats: CreepType, health_scale: float = 1.0) -> void:
	type = type_name
	hp = roundi(stats.hp * health_scale)
	_max_hp = hp
	speed = stats.speed


## 1.0 is full health, 0.0 is dead.
func health_left() -> float:
	return float(hp) / _max_hp
