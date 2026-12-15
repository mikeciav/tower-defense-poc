extends "res://tests/support/tower_test.gd"

# Built on the straight route itself, below the creeps: the route bends around it, but the tiles
# above it are still a straight corridor running down column 5, pointing at the railgun.
const AIMED_UP := Vector2i(5, 8)


func run_tests() -> void:
	expect_costs_more_than_basic("railgun")
	_test_attacks_slower_than_basic()
	_test_hits_the_whole_line()
	_test_line_event_ends_five_squares_out()
	_test_beats_basic_towers_down_a_corridor()


func _test_attacks_slower_than_basic() -> void:
	var types := GameConfig.new().tower_types
	for i in 3:
		expect(types.railgun.levels[i].cooldown > types.basic.levels[i].cooldown, "level %d slower" % (i + 1))


func _test_hits_the_whole_line() -> void:
	var game := started_game()
	game.build_tower(AIMED_UP, "railgun")
	start(game)
	var on_line: Array[Creep] = []
	for y in [6, 5, 4, 3]:  # the target at y = 6, and three more behind it, up to 5 squares away
		on_line.append(creep_at(game, y))
	var too_far := creep_at(game, 2.0)  # 6 squares from the railgun
	game.advance(Game.STEP)
	var damage: int = game.config.tower_types.railgun.levels[0].damage
	for creep in on_line:
		expect_eq(1000 - creep.hp, damage, "creep at row %d is hit" % creep.distance)
	expect_eq(too_far.hp, 1000, "creep 6 squares out is beyond the line")


func _test_line_event_ends_five_squares_out() -> void:
	var game := started_game()
	game.build_tower(AIMED_UP, "railgun")
	var events := record_attacks(game)
	start(game)
	creep_at(game, 6.0)
	game.advance(Game.STEP)
	expect_eq(events.size(), 1, "one shot")
	if events.size() == 1:
		expect_eq(events[0][0], "railgun", "type")
		expect(events[0][2].is_equal_approx(Vector2(5, 3)), "line ends 5 squares from the tower: %s" % events[0][2])


func _test_beats_basic_towers_down_a_corridor() -> void:
	var railgun := _damage_down_corridor(["railgun"])
	var basics := _damage_down_corridor(["basic", "basic"])
	expect(railgun > basics, "railgun beats two basic towers down a corridor: %d vs %d" % [railgun, basics])


func _damage_down_corridor(types: Array) -> int:
	var game := started_game()
	game.coins = 25
	var tiles := [AIMED_UP, Vector2i(6, 6)]
	for i in types.size():
		expect(game.build_tower(tiles[i], types[i]), "build %s" % types[i])
	start(game)
	var creeps: Array[Creep] = []
	for y in [6, 5, 4, 3]:
		creeps.append(creep_at(game, y))
	game.advance(10.0)
	return damage_taken(creeps)
