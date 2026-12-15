extends "res://tests/support/headless_test.gd"

const BESIDE := Vector2i(6, 4)  # the straight route runs down column 5


func run_tests() -> void:
	_test_costs_more_than_basic()
	_test_attacks_slower_than_basic()
	_test_splash_hits_everything_near_the_target()
	_test_attack_event_marks_the_blast()
	_test_beats_basic_towers_against_a_clump()


func _test_costs_more_than_basic() -> void:
	var types := GameConfig.new().tower_types
	for i in 3:
		expect(types.cannon.levels[i].cost >= 2 * types.basic.levels[i].cost,
			"cannon level %d costs at least twice basic" % (i + 1))


func _test_attacks_slower_than_basic() -> void:
	var types := GameConfig.new().tower_types
	for i in 3:
		expect(types.cannon.levels[i].cooldown > types.basic.levels[i].cooldown,
			"cannon level %d attacks slower than basic" % (i + 1))


func _test_splash_hits_everything_near_the_target() -> void:
	var game := _game()
	game.build_tower(BESIDE, "cannon")
	game.start_wave()
	game.advance(Game.STEP)  # wave starts; creeps are placed below by hand
	game.creeps.clear()
	var near: Array[Creep] = []
	for distance in [3.0, 2.0, 1.2]:  # target at 3.0, the others within 2 squares of it
		near.append(_creep_at(game, distance))
	var far := _creep_at(game, 0.5)  # 2.5 squares from the target
	game.advance(Game.STEP)
	var damage: int = game.config.tower_types.cannon.levels[0].damage
	for creep in near:
		expect_eq(1000 - creep.hp, damage, "creep at %.1f is in the blast" % creep.distance)
	expect_eq(far.hp, 1000, "creep 2.5 squares from the target is untouched")


func _test_attack_event_marks_the_blast() -> void:
	var game := _game()
	game.build_tower(BESIDE, "cannon")
	var events: Array[Array] = []
	game.tower_attacked.connect(func(type: String, from: Vector2, to: Vector2, power: float) -> void:
		events.append([type, from, to, power]))
	game.start_wave()
	game.advance(Game.STEP)
	game.creeps.clear()
	var target := _creep_at(game, 4.0)
	game.advance(Game.STEP)
	expect_eq(events.size(), 1, "one blast")
	if events.size() == 1:
		expect_eq(events[0], ["cannon", Vector2(BESIDE), game.creep_position(target), 1.0], "blast event")


func _test_beats_basic_towers_against_a_clump() -> void:
	# A tight group, and the same 20 coins spent on one cannon or two basic towers.
	var cannon_damage := _damage_to_clump(["cannon"])
	var basic_damage := _damage_to_clump(["basic", "basic"])
	expect(cannon_damage > basic_damage,
		"cannon does more to a clump than two basic towers: %d vs %d" % [cannon_damage, basic_damage])


## Eight creeps standing still on the start tile, and 20 coins of towers beside it.
func _damage_to_clump(types: Array) -> int:
	var game := _game()
	game.config.starting_coins = 20
	game.coins = 20
	for i in types.size():
		expect(game.build_tower(Vector2i(6, i), types[i]), "build %s" % types[i])
	game.start_wave()
	game.advance(Game.STEP)
	game.creeps.clear()
	for i in 8:
		_creep_at(game, 0.0)
	game.advance(10.0)
	return game.creeps.reduce(func(total: int, creep: Creep) -> int: return total + 1000 - creep.hp, 0)


func _creep_at(game: Game, distance: float) -> Creep:
	var creep := Creep.new("normal", game.config.creep_types.normal)
	creep.hp = 1000
	creep.distance = distance
	creep.speed = 0.0
	game.creeps.append(creep)
	return creep


func _game() -> Game:
	var config := GameConfig.new()
	config.starting_coins = 1000
	config.waves = normal_waves([1, 1])
	config.creep_types.normal.hp = 1000
	return Game.new(config)
