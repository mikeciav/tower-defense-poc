extends "res://tests/support/headless_test.gd"

var _results: Array[bool] = []  # what `finished` reported


func run_tests() -> void:
	_test_defaults()
	_test_building_spends_coins()
	_test_refused_tile_costs_nothing()
	_test_same_tile_twice()
	_test_no_building_during_wave()
	_test_leak_timing()
	_test_round_pays_and_moves_on()
	_test_round_waits_for_all_creeps()
	_test_doing_nothing_loses()
	_test_surviving_wins()
	_test_last_leak_on_last_life_loses()
	_test_frame_rate_does_not_matter()
	_test_time_stands_still_while_building()


func _test_defaults() -> void:
	var game := Game.new()
	expect_eq(game.lives, 5, "default lives")
	expect_eq(game.coins, 70, "default coins")
	expect_eq(game.wave, 1, "default wave")
	expect_eq(game.phase, Game.Phase.BUILDING, "default phase")
	expect_eq(game.config.tower_types["basic"].levels[0].damage, 10, "default tower damage")
	expect_eq(game.config.waves.size(), 15, "fifteen waves")
	expect_eq(Vector2i(game.config.columns, game.config.rows), Vector2i(11, 17), "board size")


func _test_building_spends_coins() -> void:
	var config := GameConfig.new()
	config.starting_coins = 10
	var game := Game.new(config)
	expect(game.build_tower(Vector2i(0, 3)), "first tower is affordable")
	expect_eq(game.coins, 0, "tower is paid for")
	expect(not game.can_afford_tower(), "can't afford another")
	expect(not game.build_tower(Vector2i(1, 3)), "second tower is refused")
	expect_eq(game.coins, 0, "coins never go negative")
	expect_eq(game.towers.size(), 1, "one tower built")


func _test_refused_tile_costs_nothing() -> void:
	var game := Game.new()
	expect(not game.build_tower(game.board.start), "start tile is refused")
	expect_eq(game.coins, 70, "refusal is free")


func _test_same_tile_twice() -> void:
	var game := Game.new()
	game.build_tower(Vector2i(0, 3))
	expect(not game.build_tower(Vector2i(0, 3)), "occupied tile is refused")
	expect_eq(game.coins, 60, "paid once")


func _test_no_building_during_wave() -> void:
	var game := Game.new()
	expect(game.start_wave(), "wave starts")
	expect(not game.can_build(Vector2i(0, 3)), "can't build during a wave")
	expect(not game.build_tower(Vector2i(0, 3)), "build is refused during a wave")
	expect(not game.start_wave(), "can't start a wave twice")


func _test_leak_timing() -> void:
	var game := Game.new(_config([1, 1, 1]))
	game.start_wave()
	game.advance(7.9)
	expect_eq(game.lives, 5, "creep is still walking (16 tiles at 2 per second)")
	game.advance(0.2)
	expect_eq(game.lives, 4, "creep reached the exit")


func _test_round_pays_and_moves_on() -> void:
	var game := Game.new(_config([2, 1, 1]))
	_play_wave(game)
	expect_eq(game.phase, Game.Phase.BUILDING, "building again")
	expect_eq(game.wave, 2, "next wave")
	expect_eq(game.lives, 3, "two leaks")
	expect_eq(game.coins, 100, "round reward paid")
	expect(game.creeps.is_empty(), "no creeps left")


func _test_round_waits_for_all_creeps() -> void:
	var config := _config([2, 1, 1])
	config.creep_interval = 10.0
	var game := Game.new(config)
	game.start_wave()
	game.advance(8.5)
	expect_eq(game.phase, Game.Phase.WAVE, "second creep hasn't entered yet")
	expect_eq(game.lives, 4, "first creep leaked")


func _test_doing_nothing_loses() -> void:
	var game := Game.new()
	_watch(game)
	_play_wave(game)
	expect_eq(game.phase, Game.Phase.LOST, "lost")
	expect_eq(game.lives, 0, "no lives left")
	expect_eq(game.coins, 70, "losing pays nothing")
	game.advance(60.0)
	expect(not game.start_wave(), "no more waves after losing")
	expect_eq(game.lives, 0, "lives stay at zero")
	expect_eq(_results, [false] as Array[bool], "reported the loss once")


func _test_surviving_wins() -> void:
	var game := Game.new(_config([1, 1, 1]))
	_watch(game)
	for i in 3:
		_play_wave(game)
	expect_eq(game.phase, Game.Phase.WON, "won")
	expect_eq(game.lives, 2, "three leaks")
	expect_eq(game.coins, 130, "only the first two rounds pay")
	expect_eq(game.wave, 3, "still on the last wave")
	expect_eq(_results, [true] as Array[bool], "reported the win once")


func _test_last_leak_on_last_life_loses() -> void:
	var config := _config([1, 1, 1])
	config.lives = 3
	var game := Game.new(config)
	for i in 3:
		_play_wave(game)
	expect_eq(game.phase, Game.Phase.LOST, "losing beats winning")


func _test_frame_rate_does_not_matter() -> void:
	var slow := _game_with_three_towers()
	var fast := _game_with_three_towers()
	slow.advance(30.0)
	for i in 3600:
		fast.advance(1.0 / 120.0)
	for property in ["lives", "coins", "wave", "phase"]:
		expect_eq(slow.get(property), fast.get(property), "same %s at any frame rate" % property)


func _test_time_stands_still_while_building() -> void:
	var game := Game.new()
	game.advance(100.0)
	expect(game.creeps.is_empty(), "no creeps before the wave starts")
	expect_eq(game.lives, 5, "no lives lost while building")
	game.start_wave()
	game.advance(0.1)
	expect_eq(game.creeps.size(), 1, "waiting time isn't saved up")


func _config(waves: Array[int]) -> GameConfig:
	var config := GameConfig.new()
	config.waves = normal_waves(waves)
	return config


func _game_with_three_towers() -> Game:
	var game := Game.new()
	for tile in [Vector2i(5, 1), Vector2i(5, 4), Vector2i(5, 7)]:
		game.build_tower(tile)
	game.start_wave()
	return game


func _play_wave(game: Game) -> void:
	expect(game.start_wave(), "wave %d starts" % game.wave)
	game.advance(60.0)


func _watch(game: Game) -> void:
	_results = []
	game.finished.connect(func(won: bool) -> void: _results.append(won))
