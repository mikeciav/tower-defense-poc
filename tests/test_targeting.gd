extends "res://tests/support/tower_test.gd"

const TOWER := Vector2i(6, 6)  # beside the straight route down column 5


func run_tests() -> void:
	_test_new_towers_target_first()
	_test_each_mode_picks_its_creep()
	_test_ties_go_to_the_creep_closest_to_the_exit()
	_test_mode_changes_only_between_waves()
	_test_upgrading_keeps_the_mode()
	_test_cannon_centers_on_its_mode_target()
	_test_railgun_aims_at_its_mode_target()
	_test_laser_picks_by_mode_then_stays_locked()


func _test_new_towers_target_first() -> void:
	var game := started_game()
	for type in game.config.tower_types:
		var tile := Vector2i(game.towers.size(), 3)
		game.build_tower(tile, type)
		expect_eq(game.tower_at(tile).targeting, Game.Targeting.FIRST, "%s starts on First" % type)


## Four creeps around the tower, each the right pick for at least one mode.
func _test_each_mode_picks_its_creep() -> void:
	var expected := {
		Game.Targeting.FIRST: "far_ahead",
		Game.Targeting.LAST: "far_behind",
		Game.Targeting.STRONG: "healthy",
		Game.Targeting.WEAK: "hurt",
		Game.Targeting.CLOSE: "hurt",
		Game.Targeting.FAR: "far_ahead",
	}
	for mode in expected:
		var game := started_game()
		game.build_tower(TOWER, "basic")
		expect(game.set_targeting(TOWER, mode), "mode %d accepted" % mode)
		start(game)
		var creeps := {
			"far_behind": creep_at(game, 5.0),  # (5, 5): 1.41 from the tower
			"healthy": creep_at(game, 5.5),     # 1.12 from the tower
			"hurt": creep_at(game, 6.0),        # (5, 6): 1.0 from the tower
			"far_ahead": creep_at(game, 7.0),   # (5, 7): 1.41 from the tower
		}
		creeps.healthy.hp = 2000
		creeps.hurt.hp = 300
		var before := {}
		for name in creeps:
			before[name] = creeps[name].hp
		game.advance(Game.STEP)
		var hit := creeps.keys().filter(func(name: String) -> bool: return creeps[name].hp < before[name])
		expect_eq(hit, [expected[mode]], "mode %d hits %s" % [mode, expected[mode]])


func _test_ties_go_to_the_creep_closest_to_the_exit() -> void:
	var game := started_game()
	game.build_tower(TOWER, "basic")
	game.set_targeting(TOWER, Game.Targeting.STRONG)
	start(game)
	var behind := creep_at(game, 5.0)
	var ahead := creep_at(game, 7.0)  # same health, same distance from the tower
	game.advance(Game.STEP)
	expect(ahead.hp < 1000 and behind.hp == 1000, "tie goes to the creep closer to the exit")


func _test_mode_changes_only_between_waves() -> void:
	var game := started_game()
	expect(not game.set_targeting(TOWER, Game.Targeting.WEAK), "no tower there")
	game.build_tower(TOWER, "basic")
	start(game)
	expect(not game.set_targeting(TOWER, Game.Targeting.WEAK), "refused during a wave")
	expect_eq(game.tower_at(TOWER).targeting, Game.Targeting.FIRST, "unchanged")


func _test_upgrading_keeps_the_mode() -> void:
	var game := started_game()
	game.build_tower(TOWER, "basic")
	game.set_targeting(TOWER, Game.Targeting.FAR)
	game.upgrade_tower(TOWER)
	expect_eq(game.tower_at(TOWER).targeting, Game.Targeting.FAR, "kept after upgrading")


func _test_cannon_centers_on_its_mode_target() -> void:
	var game := started_game()
	game.build_tower(TOWER, "cannon")
	game.set_targeting(TOWER, Game.Targeting.LAST)
	var events := record_attacks(game)
	start(game)
	var last := creep_at(game, 5.0)
	creep_at(game, 7.0)
	game.advance(Game.STEP)
	expect(events.size() == 1 and events[0][2] == game.creep_position(last), "blast centered on the last creep")


func _test_railgun_aims_at_its_mode_target() -> void:
	var game := started_game()
	game.build_tower(TOWER, "railgun")
	game.set_targeting(TOWER, Game.Targeting.WEAK)
	var events := record_attacks(game)
	start(game)
	creep_at(game, 5.0)
	var weak := creep_at(game, 7.0)
	weak.hp = 100
	game.advance(Game.STEP)
	var direction := Vector2(TOWER).direction_to(game.creep_position(weak))
	expect(events.size() == 1 and Vector2(TOWER).direction_to(events[0][2]).is_equal_approx(direction),
		"line aimed through the weakest creep")


func _test_laser_picks_by_mode_then_stays_locked() -> void:
	var game := started_game()
	game.build_tower(TOWER, "laser")
	game.set_targeting(TOWER, Game.Targeting.STRONG)
	start(game)
	var strong := creep_at(game, 6.0)
	strong.hp = 5000
	var other := creep_at(game, 7.0)
	game.advance(Game.STEP)
	var stronger := creep_at(game, 5.0)
	stronger.hp = 9000  # now the strongest, but the laser is already locked
	game.advance(1.0)
	expect(strong.hp < 5000, "picked the strongest creep at the time")
	expect_eq(stronger.hp, 9000, "stays locked instead of switching")
	expect_eq(other.hp, 1000, "never touched the weaker one")
	game.damage(strong, 100000)
	game.advance(0.5)
	expect(stronger.hp < 9000, "picked the next strongest once its creep was gone")
