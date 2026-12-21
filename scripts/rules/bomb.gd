class_name Bomb
extends RefCounted
## A cannon shell in the air. It lands after its flight time and damages every creep within its
## radius of where it lands.

var from: Vector2  # tile units
var to: Vector2
var flight: float  # seconds from launch to landing
var time_left: float
var damage: int
var radius: float


func _init(launch: Vector2, landing: Vector2, seconds: float, hit: int, blast_radius: float) -> void:
	from = launch
	to = landing
	flight = seconds
	time_left = seconds
	damage = hit
	radius = blast_radius


## How far along its flight it is: 0.0 at launch, 1.0 on landing.
func progress() -> float:
	return 1.0 - time_left / flight
