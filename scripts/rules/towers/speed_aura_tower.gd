class_name SpeedAuraTower
extends RefCounted
## Makes every tower around it attack faster. It never attacks itself.
## The buff is applied by Game.stats_for(), so this class only holds the tower's bookkeeping.

var type := "speed_aura"
var tile: Vector2i
var level: int = 1
var spent: int  # coins paid for this tower so far, including upgrades
var targeting := Game.Targeting.FIRST  # unused: auras never pick targets
var attack = null  # auras don't attack


func _init(at: Vector2i, cost: int) -> void:
	tile = at
	spent = cost


func reset() -> void:
	pass


func update(_game: Game) -> void:
	pass
