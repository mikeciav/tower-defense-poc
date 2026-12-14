extends "res://tests/support/headless_test.gd"


func run_tests() -> void:
	_test_straight_route()
	_test_route_goes_around_tower()
	_test_route_heads_straight_for_the_gap()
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
	_expect_length(board, 9.0 + 2.0 * sqrt(2.0), "sidesteps diagonally, there and back")
	expect(not board.route.has(Vector2i(4, 5)), "route avoids the tower")
	_expect_no_cut_corners(board)


func _test_route_heads_straight_for_the_gap() -> void:
	var board := Board.new(9, 12)
	for x in 8:
		board.add_tower(Vector2i(x, 5))
	# 4 diagonals to reach column 8, straight through the gap, then 4 diagonals back.
	_expect_length(board, 3.0 + 8.0 * sqrt(2.0), "diagonal to the gap and back")
	_expect_no_cut_corners(board)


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
	for x in 8:
		board.add_tower(Vector2i(x, 5))
	var halfway_down_first_diagonal := Vector2(board.route[0]).lerp(board.route[1], 0.5)
	expect(board.position_at(sqrt(2.0) / 2.0).is_equal_approx(halfway_down_first_diagonal), "along a diagonal")


func _expect_length(board: Board, expected: float, message: String) -> void:
	expect(is_equal_approx(board.route_length(), expected),
		"%s: expected %f, got %f" % [message, expected, board.route_length()])


func _expect_no_cut_corners(board: Board) -> void:
	for i in range(1, board.route.size()):
		var a := board.route[i - 1]
		var b := board.route[i]
		expect(not board.has_tower(Vector2i(a.x, b.y)) and not board.has_tower(Vector2i(b.x, a.y)),
			"step from %s to %s cuts a tower's corner" % [a, b])
