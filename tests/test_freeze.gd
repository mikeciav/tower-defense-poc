extends "res://tests/support/tower_test.gd"

const BESIDE := Vector2i(6, 4)  # the straight route runs down column 5


func run_tests() -> void:
	expect_costs_more_than_basic("freeze")
	_test_projectile_is_twice_as_fast_as_the_cannon()
	_test_slows_everything_in_the_splash()
	_test_slow_wears_off_after_five_seconds()
	_test_a_new_hit_restarts_the_slow()
	_test_strongest_slow_wins()
	_test_slowed_creeps_walk_slower()
	_test_bombs_aim_for_the_slowed_speed()


func _test_projectile_is_twice_as_fast_as_the_cannon() -> void:
	var types := GameConfig.new().tower_types
	expect_eq(types.freeze.options.bomb_seconds * 2.0, types.cannon.options.bomb_seconds, "half the flight time")
	expect_eq(types.freeze.options.splash_radius, types.cannon.options.splash_radius, "same splash")
	var game := started_game()
	game.build_tower(BESIDE, "freeze")
	start(game)
	var target := creep_at(game, 4.0)
	game.advance(Game.STEP)
	game.advance(0.2)
	expect_eq(target.hp, 1000, "still in the air after 0.2 s")
	game.advance(0.1)
	expect_eq(1000 - target.hp, types.freeze.levels[0].damage, "landed after 0.25 s")


func _test_slows_everything_in_the_splash() -> void:
	var game := started_game()
	game.build_tower(BESIDE, "freeze")
	start(game)
	var near := [creep_at(game, 4.0), creep_at(game, 3.0)]
	var far := creep_at(game, 1.5)
	game.advance(0.3)
	for creep in near:
		expect(is_equal_approx(creep.slow, 0.3), "creep in the splash slowed by 30%")
	expect_eq(far.slow, 0.0, "creep 2.5 squares away isn't slowed")


func _test_slow_wears_off_after_five_seconds() -> void:
	var game := started_game()
	game.build_tower(BESIDE, "freeze")
	start(game)
	var target := creep_at(game, 4.0)
	game.advance(0.3)  # hit
	game.towers.clear()  # no more hits, so the slow can wear off
	game.advance(4.8)
	expect(target.slow > 0.0, "still slowed just under 5 seconds after the hit")
	game.advance(0.2)
	expect_eq(target.slow, 0.0, "back to full speed after 5 seconds")


func _test_a_new_hit_restarts_the_slow() -> void:
	var creep := Creep.new("normal", GameConfig.new().creep_types.normal)
	creep.apply_slow(0.3, 5.0)
	creep.wear_off(4.0)
	creep.apply_slow(0.3, 5.0)
	creep.wear_off(4.0)
	expect(is_equal_approx(creep.slow, 0.3), "the second hit restarted the 5 seconds")


func _test_strongest_slow_wins() -> void:
	var creep := Creep.new("normal", GameConfig.new().creep_types.normal)
	creep.apply_slow(0.5, 5.0)
	creep.apply_slow(0.3, 5.0)
	expect(is_equal_approx(creep.slow, 0.5), "a weaker hit doesn't weaken the slow")
	creep.apply_slow(0.3, 5.0)
	creep.apply_slow(0.3, 5.0)
	expect(is_equal_approx(creep.slow, 0.5), "and slows don't add up")


func _test_slowed_creeps_walk_slower() -> void:
	var game := started_game()
	start(game)
	var walker := creep_at(game, 2.0)
	walker.speed = 2.0
	walker.apply_slow(0.3, 5.0)
	game.advance(1.0)
	expect(absf(walker.distance - (2.0 + 1.4)) < 0.05, "walked 1.4 tiles in a second instead of 2: %f" % walker.distance)


func _test_bombs_aim_for_the_slowed_speed() -> void:
	var game := started_game()
	game.build_tower(BESIDE, "cannon")
	start(game)
	var walker := creep_at(game, 3.0)
	walker.speed = 2.0
	walker.apply_slow(0.5, 5.0)
	game.advance(Game.STEP)
	var aim: Vector2 = game.bombs[0].to
	game.advance(0.5)
	expect(aim.distance_to(game.creep_position(walker)) < 0.1, "a slowed creep is still hit where it will be")
