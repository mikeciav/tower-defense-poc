class_name Game
extends RefCounted
## The rules of one game, from the first tower to winning or losing.
## Knows nothing about the screen: scenes call advance() and listen to the signals.

signal changed  # coins, lives, wave, phase or towers changed
signal finished(won: bool)
signal tower_fired(from: Vector2, to: Vector2)  # in tile units

enum Phase { BUILDING, WAVE, WON, LOST }

# Time moves in small fixed steps, so a slow phone gets the same result as a fast one.
const STEP := 1.0 / 60.0

var config: GameConfig
var board: Board
var phase := Phase.BUILDING
var wave: int = 1
var lives: int
var coins: int
var towers: Array[Tower] = []
var creeps: Array[Creep] = []

var _unspent_time: float = 0.0  # less than one step, carried to the next advance()
var _creeps_to_enter: int = 0
var _next_creep_in: float = 0.0


func _init(game_config: GameConfig = GameConfig.new()) -> void:
	config = game_config
	board = Board.new(config.columns, config.rows)
	lives = config.lives
	coins = config.starting_coins


func can_afford_tower() -> bool:
	return coins >= config.tower_cost


func can_build(tile: Vector2i) -> bool:
	return phase == Phase.BUILDING and board.can_build(tile)


func build_tower(tile: Vector2i) -> bool:
	if phase != Phase.BUILDING or not can_afford_tower() or not board.add_tower(tile):
		return false
	coins -= config.tower_cost
	towers.append(Tower.new(tile))
	changed.emit()
	return true


func start_wave() -> bool:
	if phase != Phase.BUILDING:
		return false
	phase = Phase.WAVE
	_unspent_time = 0.0
	_creeps_to_enter = config.waves[wave - 1]
	_next_creep_in = 0.0
	for tower in towers:
		tower.cooldown_left = 0.0
	changed.emit()
	return true


func advance(seconds: float) -> void:
	_unspent_time += seconds
	while phase == Phase.WAVE and _unspent_time >= STEP:
		_unspent_time -= STEP
		_step()
	if phase != Phase.WAVE:
		_unspent_time = 0.0


func _step() -> void:
	_let_creep_enter()
	_move_creeps()
	if phase == Phase.LOST:
		return
	_fire_towers()
	if _creeps_to_enter == 0 and creeps.is_empty():
		_finish_round()


func _let_creep_enter() -> void:
	if _creeps_to_enter == 0:
		return
	_next_creep_in -= STEP
	if _next_creep_in <= 0.0:
		creeps.append(Creep.new(config.creep_hp))
		_creeps_to_enter -= 1
		_next_creep_in += config.creep_interval


func _move_creeps() -> void:
	for creep in creeps.duplicate():
		creep.distance += config.creep_speed * STEP
		if creep.distance >= board.route_length():
			creeps.erase(creep)
			_lose_life()
			if phase == Phase.LOST:
				return


func _fire_towers() -> void:
	for tower in towers:
		tower.cooldown_left -= STEP
		if tower.cooldown_left > 0.0:
			continue
		var target := _target_for(tower)
		if target == null:
			continue
		tower.cooldown_left = config.tower_cooldown
		tower_fired.emit(Vector2(tower.tile), board.position_at(target.distance))
		target.hp -= config.tower_damage
		if target.hp <= 0:
			creeps.erase(target)


## The creep in range that is closest to the exit, or null.
func _target_for(tower: Tower) -> Creep:
	var best: Creep = null
	for creep in creeps:
		var in_range := board.position_at(creep.distance).distance_to(tower.tile) <= config.tower_range
		if in_range and (best == null or creep.distance > best.distance):
			best = creep
	return best


func _lose_life() -> void:
	lives -= 1
	if lives == 0:
		_end_game(Phase.LOST)
	else:
		changed.emit()


func _finish_round() -> void:
	if wave == config.waves.size():
		_end_game(Phase.WON)
		return
	coins += config.round_reward
	wave += 1
	phase = Phase.BUILDING
	changed.emit()


func _end_game(result: Phase) -> void:
	phase = result
	changed.emit()
	finished.emit(result == Phase.WON)
