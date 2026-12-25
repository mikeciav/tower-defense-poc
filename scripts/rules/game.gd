class_name Game
extends RefCounted
## The rules of one game, from the first tower to winning or losing.
## Knows nothing about the screen: scenes call advance() and listen to the signals.

signal changed  # coins, lives, wave, phase or towers changed
signal finished(won: bool)
# from: the tower. to: where the attack lands or ends. power: how strong this attack is compared
# with the tower's normal one (1.0). All positions in tile units.
signal tower_attacked(type: String, from: Vector2, to: Vector2, power: float)
signal bomb_landed(at: Vector2, type: String)  # in tile units; type is the tower that fired it

enum Phase { BUILDING, WAVE, WON, LOST }
# Which creep in range a tower picks. FIRST and LAST are about the way left to the exit,
# STRONG and WEAK about current health, CLOSE and FAR about distance from the tower.
enum Targeting { FIRST, LAST, STRONG, WEAK, CLOSE, FAR }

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
var towers: Array = []  # tower objects of any type, in the order they were built
# The class for each tower type in GameConfig.tower_types. A test can add a type here.
var tower_classes := {
	"basic": BasicTower,
	"cannon": CannonTower,
	"railgun": RailgunTower,
	"sniper": SniperTower,
	"laser": LaserTower,
	"speed_aura": SpeedAuraTower,
	"damage_aura": DamageAuraTower,
	"freeze": FreezeTower,
	"bank_robber": BankRobberTower,
}
var creeps: Array[Creep] = []
var bombs: Array[Bomb] = []  # in the air

var _unspent_time: float = 0.0  # less than one step, carried to the next advance()
var _creeps_to_enter: Array[String] = []  # their types, in order
var _next_creep_in: float = 0.0


func _init(game_config: GameConfig = GameConfig.new()) -> void:
	config = game_config
	board = Board.new(config.columns, config.rows)
	lives = config.lives
	coins = config.starting_coins


func tower_cost(type: String = "basic") -> int:
	return config.tower_types[type].levels[0].cost


func can_afford_tower(type: String = "basic") -> bool:
	return coins >= tower_cost(type)


func can_build(tile: Vector2i) -> bool:
	return phase == Phase.BUILDING and board.can_build(tile)


func build_tower(tile: Vector2i, type: String = "basic") -> bool:
	if not config.tower_types.has(type) or not tower_classes.has(type):
		return false
	if phase != Phase.BUILDING or not can_afford_tower(type) or not board.add_tower(tile):
		return false
	coins -= tower_cost(type)
	var tower = tower_classes[type].new(tile, tower_cost(type))
	tower.type = type
	towers.append(tower)
	changed.emit()
	return true


## A tower's damage and seconds between attacks at its level, with the auras around it applied.
## Every attack gets its numbers from here.
func stats_for(tower) -> TowerLevel:
	var stats: TowerLevel = config.tower_types[tower.type].levels[tower.level - 1]
	if is_aura(tower):
		return stats
	return TowerLevel.new(stats.cost, roundi(stats.damage * (1.0 + aura_bonus(tower, "damage"))),
		stats.cooldown / (1.0 + aura_bonus(tower, "speed")))


func is_aura(tower) -> bool:
	return config.tower_types[tower.type].options.has("aura")


## How many tiles an aura tower reaches in every direction, diagonals included, or 0 for other
## towers. A range of 2 covers a 5 x 5 square.
func aura_range(tower) -> float:
	if not is_aura(tower):
		return 0.0
	return config.tower_types[tower.type].options.aura_ranges[tower.level - 1]


## The bonus from the strongest aura of this kind ("speed" or "damage") that reaches the tower.
## Auras of the same kind don't add up, so piling copies around one tower doesn't pay.
func aura_bonus(tower, kind: String) -> float:
	var best := 0.0
	for aura in towers:
		var options: Dictionary = config.tower_types[aura.type].options
		var offset: Vector2i = (aura.tile - tower.tile).abs()
		# A square reach: up to aura_range tiles across, down or diagonally.
		if options.get("aura") == kind and maxi(offset.x, offset.y) <= aura_range(aura):
			best = maxf(best, options.aura_bonuses[aura.level - 1])
	return best


func range_for(tower) -> float:
	return config.tower_types[tower.type].range


## The tower on this tile, or null.
## Puts the game in a saved state from Setups, between waves. Its towers count as bought at
## their levels, so they sell like any other tower.
func apply_setup(setup: Dictionary) -> void:
	wave = setup.wave
	lives = setup.lives
	for entry in setup.towers:
		var type: String = entry[1]
		coins = config.tower_types[type].levels[0].cost
		build_tower(entry[0], type)
		for i in entry[2] - 1:
			coins = upgrade_cost(entry[0])
			upgrade_tower(entry[0])
	coins = setup.coins
	changed.emit()


func tower_at(tile: Vector2i):
	for tower in towers:
		if tower.tile == tile:
			return tower
	return null


## Cost of the next level, or -1 if there's no tower here or it's at max level.
func upgrade_cost(tile: Vector2i) -> int:
	var tower = tower_at(tile)
	if tower == null or tower.level == config.tower_types[tower.type].levels.size():
		return -1
	return config.tower_types[tower.type].levels[tower.level].cost


func can_upgrade(tile: Vector2i) -> bool:
	var cost := upgrade_cost(tile)
	return phase == Phase.BUILDING and cost != -1 and coins >= cost


func upgrade_tower(tile: Vector2i) -> bool:
	if not can_upgrade(tile):
		return false
	var tower = tower_at(tile)
	var cost := upgrade_cost(tile)
	coins -= cost
	tower.spent += cost
	tower.level += 1
	changed.emit()
	return true


## Coins back for selling the tower here, or 0 if there isn't one. Rounds down.
func sell_value(tile: Vector2i) -> int:
	var tower = tower_at(tile)
	return 0 if tower == null else floori(tower.spent * config.sell_refund)


func sell_tower(tile: Vector2i) -> bool:
	var tower = tower_at(tile)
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
	bombs.clear()
	for tower in towers:
		tower.reset()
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
	_land_bombs()
	_fire_towers()
	if _creeps_to_enter.is_empty() and creeps.is_empty():
		_finish_round()


func _let_creep_enter() -> void:
	if _creeps_to_enter.is_empty():
		return
	_next_creep_in -= STEP
	if _next_creep_in <= 0.0:
		var type: String = _creeps_to_enter.pop_front()
		var creep := Creep.new(type, config.creep_types[type], _health_scale())
		creep.armor = armor_for(type)
		creeps.append(creep)
		_next_creep_in += config.creep_interval


func _health_scale() -> float:
	return 1.0 + config.health_growth * maxi(0, wave - config.growth_starts_after)


func _move_creeps() -> void:
	for creep in creeps.duplicate():
		creep.distance += creep.current_speed() * STEP
		creep.wear_off(STEP)
		if creep.distance >= board.route_length():
			creeps.erase(creep)
			_lose_life()
			if phase == Phase.LOST:
				return


func _fire_towers() -> void:
	for tower in towers:
		tower.update(self)


## Changes how the tower on this tile picks its target. Only between waves.
func set_targeting(tile: Vector2i, mode: Targeting) -> bool:
	var tower = tower_at(tile)
	if phase != Phase.BUILDING or tower == null:
		return false
	tower.targeting = mode
	changed.emit()
	return true


## The creep within range of a point that the targeting mode picks, or null. Ties go to the
## creep closest to the exit. For tower attacks.
func target_for(from: Vector2, tiles_range: float, mode: Targeting = Targeting.FIRST) -> Creep:
	var best: Creep = null
	var best_score := 0.0
	for creep in creeps:
		var spot := creep_position(creep)
		if spot.distance_to(from) > tiles_range:
			continue
		var score := _target_score(creep, spot.distance_to(from), mode)
		var better := best == null or score > best_score + TIME_TOLERANCE
		var tied := best != null and absf(score - best_score) <= TIME_TOLERANCE
		if better or (tied and creep.distance > best.distance):
			best = creep
			best_score = score
	return best


## Higher is better for the mode.
func _target_score(creep: Creep, distance_from_tower: float, mode: Targeting) -> float:
	match mode:
		Targeting.LAST:
			return -creep.distance
		Targeting.STRONG:
			return creep.hp
		Targeting.WEAK:
			return -creep.hp
		Targeting.CLOSE:
			return -distance_from_tower
		Targeting.FAR:
			return distance_from_tower
	return creep.distance  # FIRST


func creep_position(creep: Creep) -> Vector2:
	return board.position_at(creep.distance)


## Puts a bomb in the air. It lands and does its damage on a later step.
func launch(bomb: Bomb) -> void:
	bombs.append(bomb)


## Where a creep will be after this many seconds if it keeps walking. For aiming bombs.
func future_position(creep: Creep, seconds: float) -> Vector2:
	return board.position_at(creep.distance + creep.current_speed() * seconds)


func _land_bombs() -> void:
	for bomb in bombs.duplicate():
		bomb.time_left -= STEP
		if bomb.time_left > TIME_TOLERANCE:
			continue
		bombs.erase(bomb)
		bomb_landed.emit(bomb.to, bomb.type)
		for creep in creeps_near(bomb.to, bomb.radius):
			if bomb.slow > 0.0:
				creep.apply_slow(bomb.slow, bomb.slow_seconds)
			damage(creep, bomb.damage, bomb.pierces_armor)


## Coins earned during a wave, such as a Bank Robber's hits.
func add_coins(amount: int) -> void:
	coins += amount
	changed.emit()


## Every creep within radius tiles of a point. For tower attacks.
func creeps_near(center: Vector2, radius: float) -> Array[Creep]:
	return creeps.filter(func(creep: Creep) -> bool: return creep_position(creep).distance_to(center) <= radius)


## How much armor a creep of this type has when it enters during the current wave.
func armor_for(type: String) -> int:
	var waves_past := maxi(0, wave - config.armor_starts_after)
	var from_wave := ceili(float(waves_past) / config.armor_every_waves)  # 1 as soon as it starts
	return from_wave + config.creep_types[type].armor


## Damages a creep: armor comes off each hit unless the attack pierces it, but a hit always does
## at least min_damage. A creep that dies is removed and pays its bounty. For tower attacks.
func damage(creep: Creep, amount: int, pierces_armor: bool = false) -> void:
	if not creeps.has(creep):
		return  # already dead
	creep.hp -= amount if pierces_armor else maxi(config.min_damage, amount - creep.armor)
	if creep.hp <= 0:
		creeps.erase(creep)
		add_coins(config.creep_types[creep.type].bounty)


func _lose_life() -> void:
	lives -= 1
	if lives == 0:
		_end_game(Phase.LOST)
	else:
		changed.emit()


func _finish_round() -> void:
	bombs.clear()  # anything still in the air would land in an empty field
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
