class_name BeamAttack
extends RefCounted
## Locks onto one creep and hits it on a steady beat, harder the longer it stays locked: each
## full second on the same creep adds the base damage once more, up to the type's max_power.
## It picks a creep with its tower's targeting mode, and only picks again once that creep dies
## or leaves range.

var cooldown_left: float = 0.0  # seconds until the next hit
var target: Creep
var seconds_locked: float = 0.0
var power: float = 0.0  # strength of the last hit, for drawing the beam


func reset() -> void:
	cooldown_left = 0.0
	target = null
	seconds_locked = 0.0
	power = 0.0


## One fixed step of the game for this tower.
func update(tower, game: Game) -> void:
	var from := Vector2(tower.tile)
	var tiles_range := game.range_for(tower)
	if target and (not game.creeps.has(target) or game.creep_position(target).distance_to(from) > tiles_range):
		target = null  # its creep died or walked away: the ramp starts over
	if target == null:
		target = game.target_for(from, tiles_range, tower.targeting)
		seconds_locked = 0.0
	else:
		seconds_locked += Game.STEP
	cooldown_left -= Game.STEP
	if target == null or cooldown_left > Game.TIME_TOLERANCE:
		return
	var stats := game.stats_for(tower)
	var max_power: int = game.config.tower_types[tower.type].options.max_power
	var hit_power := mini(1 + floori(seconds_locked + Game.TIME_TOLERANCE), max_power)
	power = hit_power
	cooldown_left = stats.cooldown
	game.tower_attacked.emit(tower.type, from, game.creep_position(target), power)
	game.damage(target, stats.damage * hit_power)
