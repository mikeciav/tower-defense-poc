extends "res://tests/support/tower_test.gd"

const BESIDE := Vector2i(6, 4)  # the straight route runs down column 5


func run_tests() -> void:
	expect_costs_more_than_basic("bank_robber")
	_test_every_hit_steals_a_coin()
	_test_hits_one_creep_at_a_time()
	_test_upgrades_only_attack_faster()
	_test_speed_aura_helps_but_does_not_stack()


func _test_every_hit_steals_a_coin() -> void:
	var game := started_game()
	game.build_tower(BESIDE, "bank_robber")
	var coins := game.coins
	var events := record_attacks(game)
	start(game)
	var target := creep_at(game, 4.0)
	game.advance(5.0)
	expect(events.size() >= 3, "kept hitting: %d hits" % events.size())
	expect_eq(game.coins - coins, events.size(), "one coin per hit")
	var damage: int = game.config.tower_types.bank_robber.levels[0].damage
	expect(damage <= 5, "very little damage")
	expect_eq(1000 - target.hp, damage * events.size(), "a little damage per hit")


func _test_hits_one_creep_at_a_time() -> void:
	var game := started_game()
	game.build_tower(BESIDE, "bank_robber")
	start(game)
	var first := creep_at(game, 4.5)
	var second := creep_at(game, 4.0)  # right next to it
	game.advance(Game.STEP)
	expect(first.hp < 1000 and second.hp == 1000, "only the target is hit")


func _test_upgrades_only_attack_faster() -> void:
	var levels := GameConfig.new().tower_types.bank_robber.levels
	for i in range(1, levels.size()):
		expect_eq(levels[i].damage, levels[0].damage, "level %d damage unchanged" % (i + 1))
		expect(levels[i].cooldown < levels[i - 1].cooldown, "level %d attacks faster" % (i + 1))
	expect_eq(GameConfig.new().tower_types.bank_robber.options.coins_per_hit, 1, "always 1 coin per hit")


func _test_speed_aura_helps_but_does_not_stack() -> void:
	var game := started_game()
	game.build_tower(BESIDE, "bank_robber")
	var base: float = game.stats_for(game.tower_at(BESIDE)).cooldown
	game.build_tower(Vector2i(7, 4), "speed_aura")
	game.build_tower(Vector2i(7, 5), "speed_aura")
	expect(is_equal_approx(game.stats_for(game.tower_at(BESIDE)).cooldown, base / 1.2), "one aura's worth of speed")
