class_name Tower
extends RefCounted

var tile: Vector2i
var cooldown_left: float = 0.0  # seconds until it can fire again


func _init(at: Vector2i) -> void:
	tile = at
