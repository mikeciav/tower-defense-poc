class_name LineAttack
extends RefCounted
## Fires a straight line from the tower through the creep its tower's targeting mode picks. The line
## is the tower type's line_length long, and hits every creep within half its line_width.

var cooldown_left: float = 0.0  # seconds until it can fire again


func reset() -> void:
	cooldown_left = 0.0


## One fixed step of the game for this tower.
func update(tower, game: Game) -> void:
	cooldown_left -= Game.STEP
	if cooldown_left > Game.TIME_TOLERANCE:
		return
	var from := Vector2(tower.tile)
	var target := game.target_for(from, game.range_for(tower), tower.targeting)
	if target == null:
		return
	var stats := game.stats_for(tower)
	var options: Dictionary = game.config.tower_types[tower.type].options
	cooldown_left = stats.cooldown
	var direction := from.direction_to(game.creep_position(target))
	var end: Vector2 = from + direction * options.line_length
	game.tower_attacked.emit(tower.type, from, end, 1.0)
	for creep in game.creeps.duplicate():
		var spot := game.creep_position(creep)
		if Geometry2D.get_closest_point_to_segment(spot, from, end).distance_to(spot) <= options.line_width / 2.0:
			game.damage(creep, stats.damage)
