class_name FreezeTower
extends RefCounted
## Lobs fast ice balls that barely hurt, but slow every creep they splash.

var type := "freeze"
var tile: Vector2i
var level: int = 1
var spent: int  # coins paid for this tower so far, including upgrades
var targeting := Game.Targeting.FIRST
var attack := SplashAttack.new()


func _init(at: Vector2i, cost: int) -> void:
	tile = at
	spent = cost


## Called at the start of every wave.
func reset() -> void:
	attack.reset()


## Called once per fixed step during a wave.
func update(game: Game) -> void:
	attack.update(self, game)
