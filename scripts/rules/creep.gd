class_name Creep
extends RefCounted

var hp: int
var distance: float = 0.0  # tiles walked along the route


func _init(starting_hp: int) -> void:
	hp = starting_hp
