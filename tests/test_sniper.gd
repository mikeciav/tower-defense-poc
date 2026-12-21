extends "res://tests/support/tower_test.gd"

const FAR := Vector2i(10, 8)  # 5 squares from the straight route down column 5


func run_tests() -> void:
	expect_costs_more_than_basic("sniper")
	_test_slowest_of_all_towers()
	_test_reaches_far_and_hits_hard()
	_test_basic_towers_cannot_cover_that_far()


func _test_slowest_of_all_towers() -> void:
	var types := GameConfig.new().tower_types
	for type in types:
		if type != "sniper":
			for i in 3:
				expect(types.sniper.levels[i].cooldown > types[type].levels[i].cooldown,
					"sniper level %d slower than %s" % [i + 1, type])


func _test_reaches_far_and_hits_hard() -> void:
	var game := started_game()
	game.build_tower(FAR, "sniper")
	var events := record_attacks(game)
	start(game)
	var target := creep_at(game, 8.0)  # (5, 8): exactly 5 squares away
	game.advance(Game.STEP)
	var stats: TowerLevel = game.config.tower_types.sniper.levels[0]
	expect_eq(1000 - target.hp, stats.damage, "one big hit")
	expect(stats.damage >= 4 * game.config.tower_types.basic.levels[0].damage, "hits at least 4x as hard as basic")
	expect_eq(events.size(), 1, "one shot")


func _test_basic_towers_cannot_cover_that_far() -> void:
	var game := started_game()
	game.build_tower(FAR, "basic")
	start(game)
	var target := creep_at(game, 8.0)
	game.advance(10.0)
	expect_eq(target.hp, 1000, "a basic tower 5 squares away never fires")
