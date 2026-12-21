class_name SingleTargetAttack
extends RefCounted
## Hits one creep at a time: whichever creep its tower's targeting mode picks.

var cooldown_left: float = 0.0  # seconds until it can fire again


func reset() -> void:
	cooldown_left = 0.0


## One fixed step of the game for this tower.
func update(tower, game: Game) -> void:
	cooldown_left -= Game.STEP
	if cooldown_left > Game.TIME_TOLERANCE:
		return
	var target := game.target_for(Vector2(tower.tile), game.range_for(tower), tower.targeting)
	if target == null:
		return
	var stats := game.stats_for(tower)
	cooldown_left = stats.cooldown
	game.tower_attacked.emit(tower.type, Vector2(tower.tile), game.creep_position(target), 1.0)
	game.damage(target, stats.damage)
