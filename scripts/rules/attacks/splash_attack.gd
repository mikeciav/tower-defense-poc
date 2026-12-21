class_name SplashAttack
extends RefCounted
## Fires at the creep its tower's targeting mode picks, and damages every creep within the tower
## type's splash_radius of it.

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
	var center := game.creep_position(target)
	game.tower_attacked.emit(tower.type, Vector2(tower.tile), center, 1.0)
	var radius: float = game.config.tower_types[tower.type].options.splash_radius
	for creep in game.creeps_near(center, radius):
		game.damage(creep, stats.damage)
