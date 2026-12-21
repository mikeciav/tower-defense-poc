extends "res://tests/support/tower_test.gd"

const BESIDE := Vector2i(6, 4)  # the straight route runs down column 5


func run_tests() -> void:
	expect_costs_more_than_basic("cannon")
	_test_attacks_slower_than_basic()
	_test_damage_makes_up_for_the_delay()
	_test_bomb_only_hurts_when_it_lands()
	_test_launch_and_landing_events()
	_test_aims_where_a_walking_creep_will_be()
	_test_bomb_lands_even_if_its_target_died()
	_test_no_bombs_carry_into_the_next_wave()
	_test_beats_basic_towers_against_a_clump()


func _test_attacks_slower_than_basic() -> void:
	var types := GameConfig.new().tower_types
	for i in 3:
		expect(types.cannon.levels[i].cooldown > types.basic.levels[i].cooldown,
			"cannon level %d attacks slower than basic" % (i + 1))


func _test_damage_makes_up_for_the_delay() -> void:
	var levels := GameConfig.new().tower_types.cannon.levels
	expect_eq(levels.map(func(level: TowerLevel) -> int: return level.damage), [15, 22, 32], "damage by level")
	expect_eq(GameConfig.new().tower_types.cannon.options.bomb_seconds, 0.5, "half a second in the air")


func _test_bomb_only_hurts_when_it_lands() -> void:
	var game := started_game()
	game.build_tower(BESIDE, "cannon")
	start(game)
	var near: Array[Creep] = []
	for distance in [4.0, 3.0, 2.2]:  # target at 4.0, the others within 2 squares of it
		near.append(creep_at(game, distance))
	var far := creep_at(game, 1.5)  # 2.5 squares from the target
	game.advance(Game.STEP)
	expect_eq(game.bombs.size(), 1, "a bomb is in the air")
	game.advance(0.45)
	expect_eq(damage_taken(near), 0, "nothing hurt while it flies")
	game.advance(0.1)
	var damage: int = game.config.tower_types.cannon.levels[0].damage
	for creep in near:
		expect_eq(1000 - creep.hp, damage, "creep at %.1f is in the blast" % creep.distance)
	expect_eq(far.hp, 1000, "creep 2.5 squares from the landing spot is untouched")
	expect(game.bombs.is_empty(), "the bomb is gone once it lands")


func _test_launch_and_landing_events() -> void:
	var game := started_game()
	game.build_tower(BESIDE, "cannon")
	var launches := record_attacks(game)
	var landings: Array[Vector2] = []
	game.bomb_landed.connect(func(at: Vector2, _type: String) -> void: landings.append(at))
	start(game)
	var target := creep_at(game, 4.0)
	game.advance(Game.STEP)
	expect_eq(launches.size(), 1, "one launch")
	expect_eq(landings.size(), 0, "not landed yet")
	if launches.size() == 1:
		expect_eq(launches[0], ["cannon", Vector2(BESIDE), game.creep_position(target), 1.0], "launch aims at the landing spot")
	game.advance(0.5)
	expect_eq(landings, [game.creep_position(target)] as Array[Vector2], "lands where it aimed")


func _test_aims_where_a_walking_creep_will_be() -> void:
	var game := started_game()
	game.build_tower(BESIDE, "cannon")
	start(game)
	var walker := creep_at(game, 3.0)
	walker.speed = 2.0
	game.advance(Game.STEP)
	var aim: Vector2 = game.bombs[0].to
	game.advance(0.5)
	expect(aim.distance_to(game.creep_position(walker)) < 0.1, "landed on the walking creep: %s vs %s" % [aim, game.creep_position(walker)])
	expect(walker.hp < 1000, "the walking creep was hit")


func _test_bomb_lands_even_if_its_target_died() -> void:
	var game := started_game()
	game.build_tower(BESIDE, "cannon")
	start(game)
	var target := creep_at(game, 4.0)
	var neighbour := creep_at(game, 3.5)
	game.advance(Game.STEP)
	game.damage(target, 100000)  # another tower finishes it mid-flight
	game.advance(0.5)
	expect(neighbour.hp < 1000, "the blast still hits whatever is there")


func _test_no_bombs_carry_into_the_next_wave() -> void:
	var game := started_game()
	game.build_tower(BESIDE, "cannon")
	start(game)
	creep_at(game, 4.0)
	game.advance(Game.STEP)
	game.creeps.clear()  # wave ends while the bomb is in the air
	game.advance(Game.STEP)
	expect_eq(game.phase, Game.Phase.BUILDING, "between waves")
	expect(game.bombs.is_empty(), "no bomb left over")


func _test_beats_basic_towers_against_a_clump() -> void:
	# A tight group, and the same 20 coins spent on one cannon or two basic towers.
	var cannon_damage := _damage_to_clump(["cannon"])
	var basic_damage := _damage_to_clump(["basic", "basic"])
	expect(cannon_damage > basic_damage,
		"cannon does more to a clump than two basic towers: %d vs %d" % [cannon_damage, basic_damage])


## Eight creeps standing still on the start tile, and 20 coins of towers beside it.
func _damage_to_clump(types: Array) -> int:
	var game := started_game()
	game.coins = 20
	for i in types.size():
		expect(game.build_tower(Vector2i(6, i), types[i]), "build %s" % types[i])
	start(game)
	var creeps: Array[Creep] = []
	for i in 8:
		creeps.append(creep_at(game, 0.0))
	game.advance(10.0)
	return damage_taken(creeps)
