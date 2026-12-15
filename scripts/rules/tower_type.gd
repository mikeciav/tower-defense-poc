class_name TowerType
extends RefCounted
## The numbers for one kind of tower. Its behavior is in its class in scripts/rules/towers/.

var name: String  # shown in the build menu
var range: float  # tiles, center to center
var levels: Array[TowerLevel]  # level 1 is what building buys
var options: Dictionary  # numbers only some attacks use, such as a splash radius


func _init(display_name: String, tiles_range: float, type_levels: Array[TowerLevel],
		type_options: Dictionary = {}) -> void:
	name = display_name
	range = tiles_range
	levels = type_levels
	options = type_options
