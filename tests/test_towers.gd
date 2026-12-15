extends "res://tests/support/headless_test.gd"

const TILE := Vector2i(0, 3)


func run_tests() -> void:
	_test_default_levels()
	_test_upgrade_costs_and_levels()
	_test_cannot_upgrade_past_max()
	_test_cannot_afford_upgrade()
	_test_sell_refunds_half_of_everything_paid()
	_test_selling_frees_the_tile()
	_test_nothing_changes_during_a_wave()
	_test_empty_tiles_cannot_be_upgraded_or_sold()
	_test_higher_levels_fire_harder_and_faster()


func _test_default_levels() -> void:
	var levels := GameConfig.new().tower_types["basic"].levels
	expect_eq(levels.size(), 3, "three levels")
	expect_eq(levels.map(func(l: TowerLevel) -> int: return l.cost), [10, 15, 20], "costs")
	for i in range(1, levels.size()):
		expect(levels[i].damage > levels[i - 1].damage, "level %d does more damage" % (i + 1))
		expect(levels[i].cooldown < levels[i - 1].cooldown, "level %d fires faster" % (i + 1))


func _test_upgrade_costs_and_levels() -> void:
	var game := _game(100)
	game.build_tower(TILE)
	expect_eq(game.upgrade_cost(TILE), 15, "first upgrade cost")
	expect(game.upgrade_tower(TILE), "upgrade to 2")
	expect_eq(game.tower_at(TILE).level, 2, "level 2")
	expect_eq(game.coins, 75, "paid 10 + 15")
	expect_eq(game.upgrade_cost(TILE), 20, "second upgrade cost")
	expect(game.upgrade_tower(TILE), "upgrade to 3")
	expect_eq(game.tower_at(TILE).level, 3, "level 3")
	expect_eq(game.coins, 55, "paid 10 + 15 + 20")


func _test_cannot_upgrade_past_max() -> void:
	var game := _game(100)
	game.build_tower(TILE)
	game.upgrade_tower(TILE)
	game.upgrade_tower(TILE)
	expect_eq(game.upgrade_cost(TILE), -1, "no cost at max level")
	expect(not game.can_upgrade(TILE), "can't upgrade at max level")
	expect(not game.upgrade_tower(TILE), "upgrade refused at max level")
	expect_eq(game.coins, 55, "nothing charged")


func _test_cannot_afford_upgrade() -> void:
	var game := _game(24)
	game.build_tower(TILE)
	expect(not game.can_upgrade(TILE), "14 coins can't pay 15")
	expect(not game.upgrade_tower(TILE), "upgrade refused")
	expect_eq(game.tower_at(TILE).level, 1, "still level 1")
	expect_eq(game.coins, 14, "nothing charged")


func _test_sell_refunds_half_of_everything_paid() -> void:
	var game := _game(1000)
	for upgrades in 3:
		var tile := Vector2i(upgrades * 2, 3)
		game.build_tower(tile)
		for i in upgrades:
			game.upgrade_tower(tile)
		var coins := game.coins
		var expected: int = [5, 12, 22][upgrades]
		expect_eq(game.sell_value(tile), expected, "level %d sells for" % (upgrades + 1))
		expect(game.sell_tower(tile), "sold level %d" % (upgrades + 1))
		expect_eq(game.coins, coins + expected, "level %d refund" % (upgrades + 1))


func _test_selling_frees_the_tile() -> void:
	var game := _game(100)
	game.build_tower(Vector2i(5, 5))
	var detour := game.board.route_length()
	var changes := [0]
	game.changed.connect(func() -> void: changes[0] += 1)
	game.sell_tower(Vector2i(5, 5))
	expect(game.tower_at(Vector2i(5, 5)) == null, "tower is gone")
	expect(game.towers.is_empty(), "no towers left")
	expect(not game.board.has_tower(Vector2i(5, 5)), "tile is free")
	expect(game.board.route_length() < detour, "route goes straight again")
	expect_eq(changes[0], 1, "listeners told once")
	expect(game.build_tower(Vector2i(5, 5)), "can build there again")


func _test_nothing_changes_during_a_wave() -> void:
	var game := _game(100)
	game.build_tower(TILE)
	game.start_wave()
	expect(not game.can_upgrade(TILE), "no upgrading during a wave")
	expect(not game.upgrade_tower(TILE), "upgrade refused during a wave")
	expect(not game.sell_tower(TILE), "sell refused during a wave")
	expect_eq(game.coins, 90, "nothing charged or refunded")


func _test_empty_tiles_cannot_be_upgraded_or_sold() -> void:
	var game := _game(100)
	expect_eq(game.upgrade_cost(TILE), -1, "no upgrade cost")
	expect(not game.upgrade_tower(TILE), "nothing to upgrade")
	expect(not game.sell_tower(TILE), "nothing to sell")
	expect_eq(game.coins, 100, "nothing changed")


func _test_higher_levels_fire_harder_and_faster() -> void:
	for level in [1, 2, 3]:
		var config := GameConfig.new()
		config.starting_coins = 100
		config.waves = normal_waves([1, 1])
		config.creep_types["normal"].hp = 10000
		config.creep_types["normal"].speed = 0.0  # stays on the start tile, beside the tower
		var game := Game.new(config)
		game.build_tower(Vector2i(6, 0))
		for i in level - 1:
			game.upgrade_tower(Vector2i(6, 0))
		var shots := [0]
		game.tower_attacked.connect(func(_type: String, _from: Vector2, _to: Vector2, _power: float) -> void: shots[0] += 1)
		game.start_wave()
		game.advance(10.5)
		var stats: TowerLevel = config.tower_types["basic"].levels[level - 1]
		expect_eq(shots[0], floori(10.5 / stats.cooldown) + 1, "level %d shots in 10.5 seconds" % level)
		expect_eq(10000 - game.creeps[0].hp, shots[0] * stats.damage, "level %d damage per shot" % level)


func _game(coins: int) -> Game:
	var config := GameConfig.new()
	config.starting_coins = coins
	return Game.new(config)
