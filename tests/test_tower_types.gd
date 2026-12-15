extends "res://tests/support/headless_test.gd"

const OPEN := Vector2i(0, 3)
const BESIDE := Vector2i(6, 3)  # the straight route runs down column 5


func run_tests() -> void:
	_test_every_configured_type_builds()
	_test_unknown_type_is_refused()
	_test_towers_use_their_own_type()
	_test_each_tower_has_its_own_attack()
	_test_attack_event()


func _test_every_configured_type_builds() -> void:
	for type in GameConfig.new().tower_types:
		expect(Game.new().tower_classes.has(type), "%s has a class" % type)
		var game := _game(1000)
		var cost: int = game.config.tower_types[type].levels[0].cost
		expect(game.build_tower(OPEN, type), "%s builds" % type)
		var tower = game.tower_at(OPEN)
		expect_eq(tower.type, type, "built the right type")
		expect_eq(tower.spent, cost, "%s cost" % type)
		expect_eq(game.coins, 1000 - cost, "%s paid" % type)


func _test_unknown_type_is_refused() -> void:
	var game := _game(100)
	expect(not game.build_tower(OPEN, "nonsense"), "unknown type refused")
	expect_eq(game.coins, 100, "nothing charged")
	expect(game.tower_at(OPEN) == null, "nothing built")
	expect(not game.board.has_tower(OPEN), "tile still free")


func _test_towers_use_their_own_type() -> void:
	var game := _game(100)
	var slow_levels: Array[TowerLevel] = [TowerLevel.new(7, 1, 1.0), TowerLevel.new(9, 2, 1.0), TowerLevel.new(11, 3, 1.0)]
	game.config.tower_types["slow"] = TowerType.new("Slow", 1.0, slow_levels)
	game.tower_classes["slow"] = BasicTower
	expect(game.build_tower(OPEN, "slow"), "test type builds")
	var tower = game.tower_at(OPEN)
	expect_eq(tower.type, "slow", "type recorded")
	expect_eq(game.coins, 93, "paid the test type's price")
	expect_eq(game.upgrade_cost(OPEN), 9, "test type's upgrade price")
	expect_eq(game.range_for(tower), 1.0, "test type's range")
	expect_eq(game.stats_for(tower).damage, 1, "test type's level 1")
	game.upgrade_tower(OPEN)
	expect_eq(game.stats_for(tower).damage, 2, "test type's level 2")
	expect_eq(game.sell_value(OPEN), 8, "half of 7 + 9")
	expect_eq(Game.new().tower_classes.has("slow"), false, "other games are untouched")


func _test_each_tower_has_its_own_attack() -> void:
	var game := _game(100)
	game.build_tower(OPEN)
	game.build_tower(Vector2i(1, 3))
	expect(game.tower_at(OPEN).attack != game.tower_at(Vector2i(1, 3)).attack, "separate attack objects")


func _test_attack_event() -> void:
	var game := _game(100)
	game.config.waves = normal_waves([1, 1])
	game.config.creep_types["normal"].hp = 1
	game.build_tower(BESIDE)
	var events: Array[Array] = []
	game.tower_attacked.connect(func(type: String, from: Vector2, to: Vector2, power: float) -> void:
		events.append([type, from, to, power]))
	game.start_wave()
	game.advance(60.0)
	expect_eq(events.size(), 1, "one attack")
	if events.size() == 1:
		expect_eq(events[0][0], "basic", "type")
		expect_eq(events[0][1], Vector2(BESIDE), "from the tower")
		expect(events[0][2].distance_to(Vector2(BESIDE)) <= 1.5, "to a creep in range: %s" % events[0][2])
		expect_eq(events[0][3], 1.0, "power")


func _game(coins: int) -> Game:
	var config := GameConfig.new()
	config.starting_coins = coins
	return Game.new(config)
