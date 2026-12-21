class_name SplashAttack
extends RefCounted
## Lobs a bomb at the creep its tower's targeting mode picks, aimed where that creep will be when
## the bomb lands. The bomb damages every creep within splash_radius of where it lands.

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
	var options: Dictionary = game.config.tower_types[tower.type].options
	var landing := game.future_position(target, options.bomb_seconds)
	game.tower_attacked.emit(tower.type, Vector2(tower.tile), landing, 1.0)
	game.launch(Bomb.new(Vector2(tower.tile), landing, options.bomb_seconds, stats.damage, options.splash_radius))
