extends "res://tests/support/tower_test.gd"

const TOWER := Vector2i(6, 6)  # beside the straight route down column 5


func run_tests() -> void:
	expect_costs_more_than_basic("speed_aura")
	expect_costs_more_than_basic("damage_aura")
	_test_auras_never_attack()
	_test_damage_aura_buffs_towers_in_range()
	_test_speed_aura_buffs_towers_in_range()
	_test_upgrades_widen_and_strengthen()
	_test_auras_stack()
	_test_selling_an_aura_removes_its_buff()
	_test_bombs_and_lasers_are_buffed()


func _test_auras_never_attack() -> void:
	for aura in ["speed_aura", "damage_aura"]:
		var game := started_game()
		game.build_tower(TOWER, aura)
		var events := record_attacks(game)
		start(game)
		var creep := creep_at(game, 6.0)
		game.advance(5.0)
		expect(events.is_empty(), "%s never attacks" % aura)
		expect_eq(creep.hp, 1000, "%s does no damage" % aura)


func _test_damage_aura_buffs_towers_in_range() -> void:
	var game := started_game()
	game.build_tower(TOWER, "basic")
	game.build_tower(Vector2i(8, 6), "damage_aura")  # 2 squares away: in range
	expect_eq(game.stats_for(game.tower_at(TOWER)).damage, 12, "10 + 20%")
	game.build_tower(Vector2i(6, 8), "basic")
	game.build_tower(Vector2i(9, 8), "damage_aura")  # 3 squares from it: out of level-1 range
	expect_eq(game.stats_for(game.tower_at(Vector2i(6, 8))).damage, 10, "out of range: no bonus")
	start(game)
	var target := creep_at(game, 6.0)
	game.advance(Game.STEP)
	expect_eq(1000 - target.hp, 12, "the buffed tower really hits for 12")


func _test_speed_aura_buffs_towers_in_range() -> void:
	var game := started_game()
	game.build_tower(TOWER, "basic")
	game.build_tower(Vector2i(8, 6), "speed_aura")
	expect(is_equal_approx(game.stats_for(game.tower_at(TOWER)).cooldown, 1.0 / 1.2), "20% more attacks per second")
	var shots := [0]
	game.tower_attacked.connect(func(_t: String, _f: Vector2, _to: Vector2, _p: float) -> void: shots[0] += 1)
	start(game)
	creep_at(game, 6.0)
	game.advance(10.05)  # includes the shot due at exactly 10 seconds
	expect_eq(shots[0], floori(10.0 * 1.2) + 1, "shots in 10 seconds")


func _test_upgrades_widen_and_strengthen() -> void:
	var game := started_game()
	game.build_tower(TOWER, "basic")
	game.build_tower(Vector2i(10, 6), "damage_aura")  # 4 squares away
	var tower = game.tower_at(TOWER)
	expect_eq(game.stats_for(tower).damage, 10, "level 1 reaches 2 squares")
	game.upgrade_tower(Vector2i(10, 6))
	expect_eq(game.stats_for(tower).damage, 10, "level 2 reaches 3 squares")
	game.upgrade_tower(Vector2i(10, 6))
	expect_eq(game.stats_for(tower).damage, 15, "level 3 reaches 4 squares, +50%")
	expect_eq(game.aura_range(game.tower_at(Vector2i(10, 6))), 4.0, "level 3 range")


func _test_auras_stack() -> void:
	var game := started_game()
	game.build_tower(TOWER, "basic")
	game.build_tower(Vector2i(7, 6), "damage_aura")
	game.build_tower(Vector2i(6, 7), "damage_aura")
	expect_eq(game.stats_for(game.tower_at(TOWER)).damage, 14, "two +20% auras give +40%")
	game.build_tower(Vector2i(7, 7), "speed_aura")
	game.build_tower(Vector2i(7, 5), "speed_aura")
	expect(is_equal_approx(game.stats_for(game.tower_at(TOWER)).cooldown, 1.0 / 1.4), "speed stacks too")
	expect_eq(game.stats_for(game.tower_at(TOWER)).damage, 14, "speed auras don't add damage")


func _test_selling_an_aura_removes_its_buff() -> void:
	var game := started_game()
	game.build_tower(TOWER, "basic")
	game.build_tower(Vector2i(7, 6), "damage_aura")
	game.sell_tower(Vector2i(7, 6))
	expect_eq(game.stats_for(game.tower_at(TOWER)).damage, 10, "buff gone with the aura")


func _test_bombs_and_lasers_are_buffed() -> void:
	var game := started_game()
	game.build_tower(TOWER, "cannon")
	game.build_tower(Vector2i(7, 6), "damage_aura")
	start(game)
	var target := creep_at(game, 6.0)
	game.advance(0.6)
	expect_eq(1000 - target.hp, roundi(15 * 1.2), "bomb carries the bonus")
	var laser_game := started_game()
	laser_game.build_tower(TOWER, "laser")
	laser_game.build_tower(Vector2i(7, 6), "damage_aura")
	start(laser_game)
	var laser_target := creep_at(laser_game, 6.0)
	laser_game.advance(Game.STEP)
	expect_eq(1000 - laser_target.hp, roundi(4 * 1.2), "laser's first hit is buffed")
