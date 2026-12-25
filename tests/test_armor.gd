extends "res://tests/support/tower_test.gd"

const BESIDE := Vector2i(6, 4)  # the straight route runs down column 5


func run_tests() -> void:
	_test_armor_by_wave_and_type()
	_test_armor_subtracts_from_every_hit()
	_test_every_hit_does_at_least_one()
	_test_freeze_and_robber_pierce_armor()
	_test_kills_pay_a_bounty()
	_test_leaks_pay_nothing()


func _test_armor_by_wave_and_type() -> void:
	var game := Game.new()
	var expected := {1: 0, 5: 0, 6: 1, 7: 1, 8: 2, 9: 2, 10: 3, 15: 5}
	for wave in expected:
		game.wave = wave
		expect_eq(game.armor_for("normal"), expected[wave], "normal armor at wave %d" % wave)
		expect_eq(game.armor_for("fast"), expected[wave], "fast armor at wave %d" % wave)
		expect_eq(game.armor_for("tough"), expected[wave] + 2, "tough armor at wave %d" % wave)


func _test_armor_subtracts_from_every_hit() -> void:
	var game := started_game()
	start(game)
	var creep := creep_at(game, 4.0)
	creep.armor = 4
	game.damage(creep, 10)
	expect_eq(1000 - creep.hp, 6, "10 damage against 4 armor does 6")
	var tank := creep_at(game, 3.0)
	tank.armor = 4
	game.damage(tank, 45)
	expect_eq(1000 - tank.hp, 41, "a big hit barely notices")


func _test_every_hit_does_at_least_one() -> void:
	var game := started_game()
	start(game)
	var creep := creep_at(game, 4.0)
	creep.armor = 50
	game.damage(creep, 10)
	expect_eq(1000 - creep.hp, 1, "armor can't stop a hit completely")


func _test_freeze_and_robber_pierce_armor() -> void:
	for type in ["freeze", "bank_robber"]:
		var game := started_game()
		game.build_tower(BESIDE, type)
		start(game)
		var creep := creep_at(game, 4.0)
		creep.armor = 50
		game.advance(0.4)
		var damage: int = game.config.tower_types[type].levels[0].damage
		expect_eq(1000 - creep.hp, damage, "%s ignores armor" % type)
	var game := started_game()
	game.build_tower(BESIDE, "basic")
	start(game)
	var creep := creep_at(game, 4.0)
	creep.armor = 50
	game.advance(Game.STEP)
	expect_eq(1000 - creep.hp, 1, "a basic tower doesn't pierce")


func _test_kills_pay_a_bounty() -> void:
	var bounties := {"normal": 1, "fast": 1, "tough": 2}
	for type in bounties:
		var game := started_game()
		start(game)
		var creep := creep_at(game, 4.0)
		creep.type = type
		creep.hp = 5
		var coins := game.coins
		game.damage(creep, 3)
		expect_eq(game.coins, coins, "no bounty until it dies")
		game.damage(creep, 3)
		expect_eq(game.coins - coins, bounties[type], "%s pays %d" % [type, bounties[type]])


func _test_leaks_pay_nothing() -> void:
	var config := GameConfig.new()
	config.waves = normal_waves([3, 1])
	var game := Game.new(config)
	var coins := game.coins
	game.start_wave()
	game.advance(60.0)
	expect_eq(game.lives, 2, "all three leaked")
	expect_eq(game.coins - coins, config.round_reward, "only the round reward, no bounties")
