extends "res://tests/support/tower_test.gd"

const BESIDE := Vector2i(6, 4)


func run_tests() -> void:
	expect_costs_more_than_basic("laser")
	_test_ramps_up_while_locked()
	_test_stays_on_its_target()
	_test_ramp_resets_on_a_new_target()
	_test_ramp_resets_each_wave()
	_test_beats_basic_towers_against_a_tough_creep()
	_test_beam_follows_its_creep_every_frame()
	_test_reaches_full_power_on_a_creep_walking_past()
	_test_no_beam_without_a_target()


## Damage per hit: base x (1 + hits already landed on this creep), capped at 4x.
func _test_ramps_up_while_locked() -> void:
	var game := started_game()
	game.build_tower(BESIDE, "laser")
	var events := record_attacks(game)
	start(game)
	var target := creep_at(game, 4.0)
	game.advance(4.05)  # nine hits: one every 0.5 s from 0.0
	var powers := events.map(func(event: Array) -> float: return event[3])
	expect_eq(powers.slice(0, 9), [1.0, 2.0, 3.0, 4.0, 4.0, 4.0, 4.0, 4.0, 4.0], "ramp per hit")
	var base: int = game.config.tower_types.laser.levels[0].damage
	var expected: float = powers.reduce(func(total: float, power: float) -> float: return total + power, 0.0) * base
	expect_eq(1000 - target.hp, int(expected), "damage follows the ramp")


func _test_stays_on_its_target() -> void:
	var game := started_game()
	game.build_tower(BESIDE, "laser")
	var events := record_attacks(game)
	start(game)
	var first := creep_at(game, 4.0)
	game.advance(1.0)
	var closer := creep_at(game, 4.5)  # closer to the exit, which other towers would switch to
	game.advance(1.0)
	expect_eq(closer.hp, 1000, "never switched to the creep closer to the exit")
	expect(first.hp < 1000, "kept hitting the first creep")


func _test_ramp_resets_on_a_new_target() -> void:
	var game := started_game()
	game.build_tower(BESIDE, "laser")
	var events := record_attacks(game)
	start(game)
	var first := creep_at(game, 4.0)
	creep_at(game, 3.5)
	game.advance(2.1)  # three ticks into the ramp
	game.damage(first, 10000)  # another tower finishes it off
	events.clear()
	game.advance(0.5)
	expect(not events.is_empty(), "found a new target")
	if not events.is_empty():
		expect_eq(events[0][3], 1.0, "starts again at 1x")


func _test_ramp_resets_each_wave() -> void:
	var config := GameConfig.new()
	config.starting_coins = 100
	config.waves = normal_waves([1, 1])
	config.creep_types.normal.hp = 100000
	config.creep_types.normal.speed = 0.0
	var game := Game.new(config)
	game.build_tower(Vector2i(6, 0), "laser")  # beside the start, where the creep stands
	game.start_wave()
	game.advance(5.0)
	game.creeps.clear()  # end the wave by hand
	game.advance(Game.STEP)
	expect_eq(game.phase, Game.Phase.BUILDING, "between waves")
	var events := record_attacks(game)
	game.start_wave()
	game.advance(Game.STEP * 2)
	expect(not events.is_empty() and events[0][3] == 1.0, "first tick of the new wave is 1x")


func _test_beats_basic_towers_against_a_tough_creep() -> void:
	var laser := _damage_to_tough_creep(["laser"])
	var basics := _damage_to_tough_creep(["basic", "basic"])
	expect(laser > basics, "laser beats two basic towers on one long target: %d vs %d" % [laser, basics])


## The screen draws the beam from the rules every frame, so it tracks a walking creep smoothly
## instead of jumping to where the creep was at the last hit.
func _test_beam_follows_its_creep_every_frame() -> void:
	var game := started_game()
	game.build_tower(BESIDE, "laser")
	start(game)
	var walker := creep_at(game, 3.0)
	walker.speed = 1.0
	game.advance(Game.STEP)
	var view := BoardView.new()
	view.setup(game)
	for i in 5:  # five steps between hits: no new hit, but the creep keeps moving
		game.advance(Game.STEP)
		var beams: Array[Dictionary] = view.laser_beams()
		expect_eq(beams.size(), 1, "one beam")
		if beams.size() == 1:
			expect_eq(beams[0].from, Vector2(BESIDE), "beam starts at the laser")
			expect(beams[0].to.is_equal_approx(game.creep_position(walker)), "beam ends on the creep right now")
			expect_eq(beams[0].power, 1.0, "power so far")
	view.free()


func _test_no_beam_without_a_target() -> void:
	var game := started_game()
	game.build_tower(BESIDE, "laser")
	start(game)
	var target := creep_at(game, 4.0)
	game.advance(Game.STEP)
	var view := BoardView.new()
	view.setup(game)
	expect_eq(view.laser_beams().size(), 1, "locked on")
	game.damage(target, 100000)
	expect(view.laser_beams().is_empty(), "no beam once its creep is gone")
	view.free()


## The reason for the faster ramp: a normal creep is only in range for about 1.7 seconds.
func _test_reaches_full_power_on_a_creep_walking_past() -> void:
	var game := started_game()
	game.build_tower(Vector2i(6, 8), "laser")
	var events := record_attacks(game)
	game.config.waves = [{"normal": 1}, {"normal": 1}] as Array[Dictionary]
	game.config.creep_types.normal.hp = 100000
	game.start_wave()
	game.advance(30.0)
	var top: float = events.reduce(func(best: float, event: Array) -> float: return maxf(best, event[3]), 0.0)
	expect_eq(top, 4.0, "a normal creep walking past is held long enough to reach 4x")


func _damage_to_tough_creep(types: Array) -> int:
	var game := started_game()
	game.coins = 25
	for i in types.size():
		expect(game.build_tower(BESIDE + Vector2i(0, i), types[i]), "build %s" % types[i])
	start(game)
	var target := creep_at(game, 4.5)
	game.advance(10.0)
	return 1000 - target.hp
