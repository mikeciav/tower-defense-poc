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
# Adding up steps isn't exact, so a 0.8 second cooldown can end a hair above zero. This
# tolerance makes it fire on the step it should.
const TIME_TOLERANCE := 0.000001

var config: GameConfig
var board: Board
var phase := Phase.BUILDING
var wave: int = 1
var lives: int
var coins: int
var towers: Array[Tower] = []
var creeps: Array[Creep] = []

var _unspent_time: float = 0.0  # less than one step, carried to the next advance()
var _creeps_to_enter: Array[String] = []  # their types, in order
var _next_creep_in: float = 0.0


func _init(game_config: GameConfig = GameConfig.new()) -> void:
	config = game_config
	board = Board.new(config.columns, config.rows)
	lives = config.lives
	coins = config.starting_coins


func tower_cost() -> int:
	return config.tower_levels[0].cost


func can_afford_tower() -> bool:
	return coins >= tower_cost()


func can_build(tile: Vector2i) -> bool:
	return phase == Phase.BUILDING and board.can_build(tile)


func build_tower(tile: Vector2i) -> bool:
	if phase != Phase.BUILDING or not can_afford_tower() or not board.add_tower(tile):
		return false
	coins -= tower_cost()
	towers.append(Tower.new(tile, tower_cost()))
	changed.emit()
	return true


func tower_at(tile: Vector2i) -> Tower:
	for tower in towers:
		if tower.tile == tile:
			return tower
	return null


## Cost of the next level, or -1 if there's no tower here or it's at max level.
func upgrade_cost(tile: Vector2i) -> int:
	var tower := tower_at(tile)
	if tower == null or tower.level == config.tower_levels.size():
		return -1
	return config.tower_levels[tower.level].cost


func can_upgrade(tile: Vector2i) -> bool:
	var cost := upgrade_cost(tile)
	return phase == Phase.BUILDING and cost != -1 and coins >= cost


func upgrade_tower(tile: Vector2i) -> bool:
	if not can_upgrade(tile):
		return false
	var tower := tower_at(tile)
	var cost := upgrade_cost(tile)
	coins -= cost
	tower.spent += cost
	tower.level += 1
	changed.emit()
	return true


## Coins back for selling the tower here, or 0 if there isn't one. Rounds down.
func sell_value(tile: Vector2i) -> int:
	var tower := tower_at(tile)
	return 0 if tower == null else floori(tower.spent * config.sell_refund)


func sell_tower(tile: Vector2i) -> bool:
	var tower := tower_at(tile)
	if phase != Phase.BUILDING or tower == null:
		return false
	coins += sell_value(tile)
	towers.erase(tower)
	board.remove_tower(tile)
	changed.emit()
	return true


func start_wave() -> bool:
	if phase != Phase.BUILDING:
		return false
	phase = Phase.WAVE
	_unspent_time = 0.0
	_creeps_to_enter = _mix(config.waves[wave - 1])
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


## Spreads each type evenly through the wave: {"normal": 4, "tough": 2} becomes
## normal, tough, normal, normal, tough, normal.
func _mix(counts: Dictionary) -> Array[String]:
	var entries: Array[Dictionary] = []
	for type in counts:
		for i in counts[type]:
			entries.append({type = type, place = (i + 0.5) / counts[type], order = entries.size()})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.order < b.order if is_equal_approx(a.place, b.place) else a.place < b.place)
	var mixed: Array[String] = []
	for entry in entries:
		mixed.append(entry.type)
	return mixed


func _step() -> void:
	_let_creep_enter()
	_move_creeps()
	if phase == Phase.LOST:
		return
	_fire_towers()
	if _creeps_to_enter.is_empty() and creeps.is_empty():
		_finish_round()


func _let_creep_enter() -> void:
	if _creeps_to_enter.is_empty():
		return
	_next_creep_in -= STEP
	if _next_creep_in <= 0.0:
		var type: String = _creeps_to_enter.pop_front()
		creeps.append(Creep.new(type, config.creep_types[type], _health_scale()))
		_next_creep_in += config.creep_interval


func _health_scale() -> float:
	return 1.0 + config.health_growth * maxi(0, wave - config.growth_starts_after)


func _move_creeps() -> void:
	for creep in creeps.duplicate():
		creep.distance += creep.speed * STEP
		if creep.distance >= board.route_length():
			creeps.erase(creep)
			_lose_life()
			if phase == Phase.LOST:
				return


func _fire_towers() -> void:
	for tower in towers:
		tower.cooldown_left -= STEP
		if tower.cooldown_left > TIME_TOLERANCE:
			continue
		var target := _target_for(tower)
		if target == null:
			continue
		var stats := config.tower_levels[tower.level - 1]
		tower.cooldown_left = stats.cooldown
		tower_fired.emit(Vector2(tower.tile), board.position_at(target.distance))
		target.hp -= stats.damage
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
