extends "res://tests/support/headless_test.gd"

# The straight route runs down column 4, so a tower in column 5 or 3 is right beside it.
const BESIDE := Vector2i(5, 3)

var _shots := 0


func run_tests() -> void:
	_test_kills_creep_in_range()
	_test_out_of_range_never_fires()
	_test_cooldown_limits_shots()
	_test_damage_adds_up()
	_test_targets_creep_closest_to_exit()
	_test_no_shot_wasted_on_dead_creep()
	_test_tower_ready_for_next_wave()
	_test_default_game_can_be_won()


func _test_kills_creep_in_range() -> void:
	var game := _game([1, 1, 1], [BESIDE])
	_play_wave(game)
	_expect_outcome(game, 5, 1, "tower beside the route")


func _test_out_of_range_never_fires() -> void:
	var game := _game([1, 1, 1], [Vector2i(6, 3)])
	_play_wave(game)
	_expect_outcome(game, 4, 0, "tower two tiles away")


func _test_cooldown_limits_shots() -> void:
	var game := _game([1, 1, 1], [BESIDE])
	game.config.creep_types["normal"].hp = 3
	_play_wave(game)
	_expect_outcome(game, 4, 2, "3 HP creep")


func _test_damage_adds_up() -> void:
	var game := _game([1, 1, 1], [BESIDE])
	game.config.creep_types["normal"].hp = 2
	_play_wave(game)
	_expect_outcome(game, 5, 2, "2 HP creep")


func _test_targets_creep_closest_to_exit() -> void:
	var game := _game([2, 1, 1], [BESIDE])
	game.config.creep_types["normal"].hp = 2
	game.config.creep_interval = 0.3
	_play_wave(game)
	_expect_outcome(game, 4, 2, "both shots hit the leading creep")


func _test_no_shot_wasted_on_dead_creep() -> void:
	var game := _game([2, 1, 1], [BESIDE, Vector2i(3, 3)])
	game.config.creep_interval = 0.1
	_play_wave(game)
	_expect_outcome(game, 5, 2, "two towers, two creeps")


func _test_tower_ready_for_next_wave() -> void:
	var game := _game([1, 1, 1], [BESIDE])
	game.config.tower_cooldown = 1000.0
	_play_wave(game)
	_play_wave(game)
	_expect_outcome(game, 5, 2, "cooldown resets between waves")


func _test_default_game_can_be_won() -> void:
	var game := Game.new()
	for column in [
			[Vector2i(5, 1), Vector2i(5, 3), Vector2i(5, 5), Vector2i(5, 7), Vector2i(5, 9)],
			[Vector2i(3, 1), Vector2i(3, 3), Vector2i(3, 5)],
			[Vector2i(3, 7), Vector2i(3, 9), Vector2i(5, 10)],
			[Vector2i(5, 2), Vector2i(5, 4), Vector2i(5, 6)],
			[Vector2i(3, 2), Vector2i(3, 4), Vector2i(3, 6)]]:
		for tile in column:
			expect(game.build_tower(tile), "can afford %s" % tile)
		_play_wave(game)
	expect_eq(game.phase, Game.Phase.WON, "default numbers are winnable")


func _game(waves: Array[int], tiles: Array[Vector2i]) -> Game:
	var config := GameConfig.new()
	config.waves = normal_waves(waves)
	config.creep_types["normal"].hp = 1
	config.tower_damage = 1
	var game := Game.new(config)
	for tile in tiles:
		expect(game.build_tower(tile), "build %s" % tile)
	_shots = 0
	game.tower_fired.connect(func(_from: Vector2, _to: Vector2) -> void: _shots += 1)
	return game


func _play_wave(game: Game) -> void:
	game.start_wave()
	game.advance(60.0)


func _expect_outcome(game: Game, lives: int, shots: int, message: String) -> void:
	expect_eq(game.lives, lives, message + " - lives")
	expect_eq(_shots, shots, message + " - shots")
