extends "res://tests/support/headless_test.gd"


func run_tests() -> void:
	_test_default_types()
	_test_default_waves()
	_test_creeps_use_their_type()
	_test_types_are_mixed_through_the_wave()
	_test_fast_creep_overtakes()
	_test_every_type_has_its_own_picture()
	_test_health_left()
	_test_later_waves_are_tougher()


func _test_default_types() -> void:
	var types := GameConfig.new().creep_types
	var normal: CreepType = types["normal"]
	var tough: CreepType = types["tough"]
	var fast: CreepType = types["fast"]
	expect_eq(normal.hp, 50, "normal health")
	expect_eq(tough.hp, normal.hp * 2, "tough has twice the health")
	expect(tough.speed < normal.speed, "tough is slower")
	expect_eq(fast.hp, 35, "fast takes 4 hits")
	expect_eq(fast.speed, normal.speed * 2.5, "fast is 2.5x as fast")


func _test_default_waves() -> void:
	var config := GameConfig.new()
	expect_eq(config.waves.size(), 15, "fifteen waves")
	var used := {}
	for wave in config.waves:
		used.merge(wave)
	expect_eq(used.size(), config.creep_types.size(), "every type shows up, and no unknown ones")
	for type in used:
		expect(config.creep_types.has(type), "%s is a known type" % type)


func _test_creeps_use_their_type() -> void:
	for type in ["normal", "tough", "fast"]:
		var game := _game({type: 1})
		var expected: CreepType = game.config.creep_types[type]
		game.start_wave()
		game.advance(1.01)
		expect_eq(game.creeps[0].type, type, "type")
		expect_eq(game.creeps[0].hp, expected.hp, "%s health" % type)
		expect(absf(game.creeps[0].distance - expected.speed) < 0.2, "%s walks at its own speed" % type)


func _test_types_are_mixed_through_the_wave() -> void:
	var game := _game({"normal": 4, "tough": 2})
	game.config.creep_interval = 0.1
	game.start_wave()
	game.advance(1.0)
	var order := game.creeps.map(func(creep: Creep) -> String: return creep.type)
	expect_eq(order, ["normal", "tough", "normal", "normal", "tough", "normal"], "spread evenly")


func _test_fast_creep_overtakes() -> void:
	var game := _game({"tough": 1, "fast": 1})
	game.start_wave()
	game.advance(4.0)
	expect_eq(game.lives, 4, "the fast creep is out")
	expect_eq(game.creeps.size(), 1, "one creep left")
	expect_eq(game.creeps[0].type, "tough", "the tough one entered first but is still walking")


func _test_every_type_has_its_own_picture() -> void:
	var seen := {}
	for type in GameConfig.new().creep_types:
		expect(BoardView.CREEPS.has(type), "%s has a picture" % type)
		seen[BoardView.CREEPS.get(type)] = true
	expect_eq(seen.size(), GameConfig.new().creep_types.size(), "no shared pictures")


func _test_health_left() -> void:
	var game := _game({"tough": 1})
	game.build_tower(Vector2i(6, 0))
	game.start_wave()
	var creep := Creep.new("tough", game.config.creep_types["tough"])
	expect_eq(creep.health_left(), 1.0, "full health")
	game.advance(0.1)
	expect_eq(game.creeps[0].health_left(), 0.92, "one hit of 10, less 2 armor, from 100")


func _test_later_waves_are_tougher() -> void:
	var game := Game.new()
	var config := game.config
	config.waves = normal_waves([1, 1, 1, 1])
	config.lives = 100
	game.lives = 100
	config.growth_starts_after = 2
	config.health_growth = 0.5
	var seen: Array[int] = []
	for i in 4:
		game.start_wave()
		game.advance(0.1)
		seen.append(game.creeps[0].hp)
		expect_eq(game.creeps[0].health_left(), 1.0, "a tougher creep still starts at full health")
		game.advance(60.0)
	expect_eq(seen, [50, 50, 75, 100] as Array[int], "half of the base health more for each wave after the second")


func _game(wave: Dictionary) -> Game:
	var config := GameConfig.new()
	config.waves = [wave, {"normal": 1}] as Array[Dictionary]
	return Game.new(config)
