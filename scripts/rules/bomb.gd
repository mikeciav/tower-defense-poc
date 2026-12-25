class_name Bomb
extends RefCounted
## A shell in the air (from a cannon or a freeze tower). It lands after its flight time and hits
## every creep within its radius of where it lands: damage, and a slow if it carries one.

var from: Vector2  # tile units
var to: Vector2
var flight: float  # seconds from launch to landing
var time_left: float
var damage: int
var radius: float
var type: String  # the tower type that fired it, for drawing
var slow: float = 0.0  # 0 for no slow
var slow_seconds: float = 0.0
var pierces_armor := false


func _init(launch: Vector2, landing: Vector2, seconds: float, hit: int, blast_radius: float,
		tower_type: String = "cannon", slow_amount: float = 0.0, slow_time: float = 0.0) -> void:
	type = tower_type
	slow = slow_amount
	slow_seconds = slow_time
	from = launch
	to = landing
	flight = seconds
	time_left = seconds
	damage = hit
	radius = blast_radius


## How far along its flight it is: 0.0 at launch, 1.0 on landing.
func progress() -> float:
	return 1.0 - time_left / flight
