class_name Tower
extends RefCounted

var tile: Vector2i
var level: int = 1
var spent: int  # coins paid for this tower so far, including upgrades
var cooldown_left: float = 0.0  # seconds until it can fire again


func _init(at: Vector2i, cost: int) -> void:
	tile = at
	spent = cost
