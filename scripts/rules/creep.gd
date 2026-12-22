class_name Creep
extends RefCounted

var type: String  # a key in GameConfig.creep_types
var hp: int
var speed: float
var distance: float = 0.0  # tiles walked along the route
var armor: int = 0  # taken off every hit, unless the attack pierces armor
var slow: float = 0.0  # share of its speed it has lost, e.g. 0.3 walks at 70%
var slow_left: float = 0.0  # seconds until the slow wears off

var _max_hp: int


func _init(type_name: String, stats: CreepType, health_scale: float = 1.0) -> void:
	type = type_name
	hp = roundi(stats.hp * health_scale)
	_max_hp = hp
	speed = stats.speed


## 1.0 is full health, 0.0 is dead.
func health_left() -> float:
	return float(hp) / _max_hp


## Speed right now, in tiles per second, after any slow.
func current_speed() -> float:
	return speed * (1.0 - slow)


## A slowing hit. Slows don't add up: the strongest one wins, and any hit restarts the timer.
func apply_slow(amount: float, seconds: float) -> void:
	slow = maxf(slow, amount)
	slow_left = seconds


func wear_off(seconds: float) -> void:
	if slow_left <= 0.0:
		return
	slow_left -= seconds
	if slow_left <= Game.TIME_TOLERANCE:
		slow = 0.0
		slow_left = 0.0
