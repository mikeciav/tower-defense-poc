extends "res://tests/support/headless_test.gd"


func run_tests() -> void:
	_test_wave_4_setup_matches_the_phone()
	_test_setup_towers_count_as_bought()


## Read from a screenshot of the owner's phone, about to start wave 4.
func _test_wave_4_setup_matches_the_phone() -> void:
	var game := Game.new()
	game.apply_setup(Setups.wave_4())
	expect_eq(game.wave, 4, "wave")
	expect_eq(game.lives, 5, "lives")
	expect_eq(game.coins, 30, "coins")
	expect_eq(game.phase, Game.Phase.BUILDING, "between waves")
	var tiles: Array[Vector2i] = [Vector2i(4, 0)]
	for x in range(5, 10):
		tiles.append(Vector2i(x, 1))
	for x in range(4, 11):
		tiles.append(Vector2i(x, 3))
	expect_eq(game.towers.size(), 13, "13 towers")
	for tile in tiles:
		var tower = game.tower_at(tile)
		expect(tower != null and tower.type == "basic" and tower.level == 1, "basic level-1 tower at %s" % tile)
	expect(game.board.route_length() > 16.0, "creeps have to walk around the walls")


func _test_setup_towers_count_as_bought() -> void:
	var game := Game.new()
	game.apply_setup(Setups.wave_4())
	expect_eq(game.sell_value(Vector2i(4, 0)), 5, "a setup tower sells like a bought one")
	expect(game.start_wave(), "the wave can start")
