extends "res://tests/support/headless_test.gd"


func run_tests() -> void:
	_test_straight_route()
	_test_route_goes_around_tower()
	_test_last_gap_cannot_be_filled()
	_test_diagonal_gap_is_not_a_gap()
	_test_unbuildable_tiles()
	_test_position_along_route()


func _test_straight_route() -> void:
	var board := Board.new(9, 12)
	expect_eq(board.start, Vector2i(4, 0), "start")
	expect_eq(board.exit, Vector2i(4, 11), "exit")
	expect_eq(board.route_length(), 11.0, "straight route")


func _test_route_goes_around_tower() -> void:
	var board := Board.new(9, 12)
	expect(board.add_tower(Vector2i(4, 5)), "tower on the route is allowed")
	expect_eq(board.route_length(), 13.0, "detour adds two tiles")
	expect(not board.route.has(Vector2i(4, 5)), "route avoids the tower")
	for i in range(1, board.route.size()):
		var step := (board.route[i] - board.route[i - 1]).abs()
		expect_eq(step.x + step.y, 1, "no diagonal steps")


func _test_last_gap_cannot_be_filled() -> void:
	var board := Board.new(9, 12)
	for x in 8:
		expect(board.add_tower(Vector2i(x, 5)), "wall tile %d" % x)
	var route := board.route.duplicate()
	expect(not board.can_build(Vector2i(8, 5)), "last gap is blocked")
	expect(not board.add_tower(Vector2i(8, 5)), "last gap is refused")
	expect_eq(board.route, route, "refusal leaves the route alone")
	expect(board.can_build(Vector2i(0, 7)), "other tiles stay open")


func _test_diagonal_gap_is_not_a_gap() -> void:
	var board := Board.new(9, 12)
	for tile in [Vector2i(0, 5), Vector2i(1, 5), Vector2i(2, 5), Vector2i(3, 5),
			Vector2i(5, 6), Vector2i(6, 6), Vector2i(7, 6), Vector2i(8, 6)]:
		board.add_tower(tile)
	expect(not board.can_build(Vector2i(4, 6)), "a corner-to-corner gap doesn't count")


func _test_unbuildable_tiles() -> void:
	var board := Board.new(9, 12)
	board.add_tower(Vector2i(2, 2))
	for tile in [board.start, board.exit, Vector2i(2, 2), Vector2i(-1, 0), Vector2i(9, 3), Vector2i(0, 12)]:
		expect(not board.can_build(tile), "can't build on %s" % tile)


func _test_position_along_route() -> void:
	var board := Board.new(9, 12)
	expect_eq(board.position_at(0.0), Vector2(4, 0), "begins at the start")
	expect_eq(board.position_at(2.5), Vector2(4, 2.5), "between tiles")
	expect_eq(board.position_at(99.0), Vector2(4, 11), "stops at the exit")
