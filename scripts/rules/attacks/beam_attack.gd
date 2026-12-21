class_name BeamAttack
extends RefCounted
## Locks onto one creep and hits it on a steady beat, harder with each hit: the first hit does the
## base damage, the second twice that, and so on up to the type's max_power.
## It picks a creep with its tower's targeting mode, and only picks again once that creep dies
## or leaves range.

var cooldown_left: float = 0.0  # seconds until the next hit
var target: Creep
var hits_on_target: int = 0  # hits landed on the current creep
var power: float = 0.0  # strength of the last hit, for drawing the beam


func reset() -> void:
	cooldown_left = 0.0
	target = null
	hits_on_target = 0
	power = 0.0


## One fixed step of the game for this tower.
func update(tower, game: Game) -> void:
	var from := Vector2(tower.tile)
	var tiles_range := game.range_for(tower)
	if target and (not game.creeps.has(target) or game.creep_position(target).distance_to(from) > tiles_range):
		target = null  # its creep died or walked away: the ramp starts over
	if target == null:
		target = game.target_for(from, tiles_range, tower.targeting)
		hits_on_target = 0
	cooldown_left -= Game.STEP
	if target == null or cooldown_left > Game.TIME_TOLERANCE:
		return
	var stats := game.stats_for(tower)
	var max_power: int = game.config.tower_types[tower.type].options.max_power
	var hit_power := mini(1 + hits_on_target, max_power)
	hits_on_target += 1
	power = hit_power
	cooldown_left = stats.cooldown
	game.tower_attacked.emit(tower.type, from, game.creep_position(target), power)
	game.damage(target, stats.damage * hit_power)
