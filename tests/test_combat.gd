extends "res://tests/support/headless_test.gd"

# The straight route runs down column 4, so a tower in column 5 or 3 is right beside it.
const BESIDE := Vector2i(5, 3)

# Beats the default game, in build order (a tile already built on gets upgraded). Found by a
# search, not by hand.
# If changing the numbers breaks this test, check that the game can still be won.
const WINNING_MAZE: Array[Vector2i] = [
	Vector2i(5, 10), Vector2i(5, 12), Vector2i(3, 14), Vector2i(3, 6), Vector2i(2, 9), Vector2i(5, 7),
	Vector2i(3, 12), Vector2i(2, 5), Vector2i(3, 5), Vector2i(3, 8), Vector2i(4, 0), Vector2i(3, 11),
	Vector2i(0, 9), Vector2i(2, 11), Vector2i(8, 12), Vector2i(5, 4), Vector2i(5, 1), Vector2i(7, 12),
	Vector2i(1, 3), Vector2i(4, 12), Vector2i(4, 9), Vector2i(6, 12), Vector2i(6, 9), Vector2i(7, 10),
	Vector2i(1, 9), Vector2i(4, 0), Vector2i(8, 6), Vector2i(7, 6), Vector2i(6, 6), Vector2i(5, 9),
	Vector2i(3, 9), Vector2i(7, 8), Vector2i(4, 3), Vector2i(5, 4), Vector2i(6, 9), Vector2i(4, 1),
	Vector2i(7, 10), Vector2i(7, 7), Vector2i(7, 10), Vector2i(1, 3), Vector2i(6, 8), Vector2i(6, 3),
	Vector2i(1, 9), Vector2i(8, 4), Vector2i(1, 2), Vector2i(4, 14), Vector2i(5, 7), Vector2i(1, 7),
	Vector2i(5, 3), Vector2i(8, 2), Vector2i(4, 3), Vector2i(5, 2),
] = [
	Vector2i(4, 5), Vector2i(4, 1), Vector2i(4, 0), Vector2i(5, 11), Vector2i(5, 9), Vector2i(5, 10),
	Vector2i(5, 0), Vector2i(3, 10), Vector2i(2, 2), Vector2i(4, 8), Vector2i(2, 0), Vector2i(7, 8),
	Vector2i(2, 11), Vector2i(7, 3), Vector2i(2, 1), Vector2i(5, 6), Vector2i(2, 3), Vector2i(2, 8),
	Vector2i(7, 7), Vector2i(5, 8), Vector2i(3, 4), Vector2i(3, 8), Vector2i(1, 9), Vector2i(7, 9),
	Vector2i(8, 3), Vector2i(3, 6), Vector2i(5, 2), Vector2i(6, 5), Vector2i(7, 0), Vector2i(7, 6),
	Vector2i(0, 9), Vector2i(8, 10), Vector2i(6, 0), Vector2i(7, 5), Vector2i(3, 3), Vector2i(0, 11),
]

# Towers only in the columns beside the straight path, mostly maxed out. A search found this
# beating an earlier, stronger set of upgrades, which made mazing pointless.
const UPGRADED_LINES: Array[Vector2i] = [
	Vector2i(3, 4), Vector2i(5, 6), Vector2i(5, 9), Vector2i(5, 1), Vector2i(5, 8), Vector2i(5, 2),
	Vector2i(5, 10), Vector2i(5, 8), Vector2i(5, 8), Vector2i(5, 9), Vector2i(3, 7), Vector2i(5, 5),
	Vector2i(5, 1), Vector2i(5, 9), Vector2i(5, 6), Vector2i(5, 1), Vector2i(5, 8), Vector2i(3, 1),
	Vector2i(5, 1), Vector2i(5, 6), Vector2i(3, 4), Vector2i(3, 4), Vector2i(5, 1), Vector2i(3, 7),
	Vector2i(3, 7), Vector2i(5, 5), Vector2i(3, 1), Vector2i(3, 7), Vector2i(2, 10), Vector2i(2, 2),
	Vector2i(6, 10), Vector2i(5, 3), Vector2i(3, 7), Vector2i(5, 6), Vector2i(3, 4), Vector2i(2, 10),
	Vector2i(5, 6), Vector2i(3, 2), Vector2i(3, 7), Vector2i(5, 5), Vector2i(5, 2), Vector2i(2, 7),
	Vector2i(3, 8), Vector2i(2, 7), Vector2i(3, 6), Vector2i(2, 7), Vector2i(2, 9), Vector2i(2, 9),
	Vector2i(6, 1), Vector2i(3, 9), Vector2i(6, 8), Vector2i(2, 8), Vector2i(2, 7), Vector2i(3, 9),
	Vector2i(3, 9), Vector2i(3, 7), Vector2i(3, 3), Vector2i(5, 1), Vector2i(5, 9), Vector2i(2, 7),
]

var _shots := 0


func run_tests() -> void:
	_test_kills_creep_in_range()
	_test_out_of_range_never_fires()
	_test_cooldown_limits_shots()
	_test_damage_adds_up()
	_test_targets_creep_closest_to_exit()
	_test_no_shot_wasted_on_dead_creep()
	_test_tower_ready_for_next_wave()
	_test_sensible_opening_is_perfect()
	_test_default_game_can_be_won()
	_test_rows_without_a_maze_lose()
	_test_upgraded_rows_lose()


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
	game.config.tower_levels[0].cooldown = 1000.0
	_play_wave(game)
	_play_wave(game)
	_expect_outcome(game, 5, 2, "cooldown resets between waves")


func _test_sensible_opening_is_perfect() -> void:
	var game := Game.new()
	for tile in [Vector2i(3, 2), Vector2i(5, 2), Vector2i(3, 5), Vector2i(5, 5), Vector2i(3, 8), Vector2i(5, 8),
			Vector2i(3, 10), Vector2i(5, 10)]:
		game.build_tower(tile)  # the last one isn't affordable
	_play_wave(game)
	expect_eq(game.lives, 5, "towers along both sides of the path stop all of wave 1")


func _test_default_game_can_be_won() -> void:
	var game := _play_to_the_end(WINNING_MAZE)
	expect_eq(game.phase, Game.Phase.WON, "a good maze beats the default game, ended in wave %d" % game.wave)


func _test_rows_without_a_maze_lose() -> void:
	var rows: Array[Vector2i] = []
	for y in [5, 6, 4, 7, 3, 8, 2, 9, 1, 10]:
		rows.append_array([Vector2i(5, y), Vector2i(3, y)])
	for y in [5, 6, 4, 7, 3, 8, 2]:
		rows.append_array([Vector2i(6, y), Vector2i(2, y)])
	var game := _play_to_the_end(rows)
	expect_eq(game.phase, Game.Phase.LOST, "rows beside a straight path aren't enough")
	expect(game.wave > 5, "but they get past the early waves, ended in wave %d" % game.wave)


func _test_upgraded_rows_lose() -> void:
	var plan := UPGRADED_LINES
	var game := _play_to_the_end(plan)
	expect_eq(game.phase, Game.Phase.LOST, "maxed-out towers in straight lines aren't enough")
	var maxed := game.towers.filter(func(tower: Tower) -> bool: return tower.level == 3).size()
	expect(maxed >= 3, "the plan really did upgrade, %d towers at level 3" % maxed)


## Plays the default game, buying towers in this order as coins allow. A tile that already
## has a tower gets upgraded instead.
func _play_to_the_end(plan: Array[Vector2i]) -> Game:
	var game := Game.new()
	var next := 0
	while game.phase == Game.Phase.BUILDING:
		while next < plan.size():
			var tile := plan[next]
			var can_skip := game.upgrade_cost(tile) == -1 if game.tower_at(tile) else not game.board.can_build(tile)
			if can_skip:
				next += 1
			elif game.upgrade_tower(tile) or game.build_tower(tile):
				next += 1
			else:
				break  # not enough coins yet
		_play_wave(game)
	return game


func _game(waves: Array[int], tiles: Array[Vector2i]) -> Game:
	var config := GameConfig.new()
	config.waves = normal_waves(waves)
	config.creep_types["normal"].hp = 1
	config.tower_levels[0].damage = 1
	var game := Game.new(config)
	for tile in tiles:
		expect(game.build_tower(tile), "build %s" % tile)
	_shots = 0
	game.tower_fired.connect(func(_from: Vector2, _to: Vector2) -> void: _shots += 1)
	return game


func _play_wave(game: Game) -> void:
	game.start_wave()
	game.advance(120.0)


func _expect_outcome(game: Game, lives: int, shots: int, message: String) -> void:
	expect_eq(game.lives, lives, message + " - lives")
	expect_eq(_shots, shots, message + " - shots")
