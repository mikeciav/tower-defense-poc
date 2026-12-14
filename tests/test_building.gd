extends "res://tests/support/headless_test.gd"
## Taps go through the real input path, as a mouse and as a finger. A finger reaches the game
## twice, as a touch and as an emulated click, so the two can behave differently.

const TILE := Vector2i(0, 3)

var _by_touch := false
var _main: Control
var _game: Game
var _board: BoardView
var _menu: TowerMenu
var _button: Button


func run_tests() -> void:
	for by_touch in [false, true]:
		_by_touch = by_touch
		print("-- by %s" % ("touch" if by_touch else "mouse"))
		await _run_all()


func _run_all() -> void:
	await _test_tap_opens_menu()
	await _test_buying_builds_tower()
	await _test_double_tap_buys_once()
	await _test_outside_tap_only_closes()
	await _test_unaffordable_is_disabled()
	await _test_blocked_tile_is_grey_and_dead()
	await _test_no_building_during_wave()
	await _test_menu_stays_on_screen()
	await _test_back_closes_menu_and_keeps_game()


func _test_tap_opens_menu() -> void:
	await _open_game()
	expect(not _menu.visible, "menu starts closed")
	await _tap_tile(TILE)
	expect(_menu.visible, "tapping an open tile opens the menu")
	expect(_button.text.contains("10"), "the price is shown")


func _test_buying_builds_tower() -> void:
	await _open_game()
	await _tap_tile(TILE)
	await _tap(_button.get_global_rect().get_center())
	expect(_game.board.has_tower(TILE), "tower is on the tapped tile")
	expect_eq(_game.coins, 40, "tower is paid for")
	expect(not _menu.visible, "menu closes after buying")


func _test_double_tap_buys_once() -> void:
	await _open_game()
	await _tap_tile(TILE)
	var at := _button.get_global_rect().get_center()
	await _tap(at)
	await _tap(at)
	expect_eq(_game.towers.size(), 1, "one tower")
	expect_eq(_game.coins, 40, "paid once")


func _test_outside_tap_only_closes() -> void:
	await _open_game()
	await _tap_tile(TILE)
	await _tap_tile(Vector2i(8, 9))
	expect(not _menu.visible, "tapping another tile closes the menu without reopening it")
	await _tap_tile(TILE)
	expect(_menu.visible, "menu can be opened again")
	var start: Button = _main.game_screen.get_node("%StartButton")
	await _tap(start.get_global_rect().get_center())
	expect(not _menu.visible, "tapping Start closes the menu")
	expect_eq(_game.phase, Game.Phase.BUILDING, "and doesn't start the wave")
	await _tap(start.get_global_rect().get_center())
	expect_eq(_game.phase, Game.Phase.WAVE, "the next tap does")


func _test_unaffordable_is_disabled() -> void:
	await _open_game(0)
	await _tap_tile(TILE)
	expect(_menu.visible, "menu still opens")
	expect(_button.disabled, "tower is disabled")
	await _tap(_button.get_global_rect().get_center())
	expect_eq(_game.towers.size(), 0, "nothing is built")


func _test_blocked_tile_is_grey_and_dead() -> void:
	await _open_game(100)
	for x in 8:
		_game.build_tower(Vector2i(x, 5))
	expect(_board.is_greyed(Vector2i(8, 5)), "the last gap is grey")
	expect(not _board.is_greyed(Vector2i(0, 7)), "other tiles aren't")
	expect(not _board.is_greyed(Vector2i(0, 5)), "tower tiles aren't")
	await _tap_tile(Vector2i(8, 5))
	expect(not _menu.visible, "a grey tile can't be tapped")
	await _tap_tile(Vector2i(0, 5))
	expect(not _menu.visible, "a tower tile can't be tapped")
	await _tap_tile(_game.board.start)
	expect(not _menu.visible, "the start can't be tapped")


func _test_no_building_during_wave() -> void:
	await _open_game(100)
	for x in 8:
		_game.build_tower(Vector2i(x, 5))
	_game.start_wave()
	expect(not _board.is_greyed(Vector2i(8, 5)), "nothing is grey during a wave")
	await _tap_tile(TILE)
	expect(not _menu.visible, "tiles can't be tapped during a wave")


func _test_menu_stays_on_screen() -> void:
	await _open_game()
	for tile in [Vector2i(0, 0), Vector2i(8, 0), Vector2i(0, 11), Vector2i(8, 11)]:
		await _tap_tile(tile)
		expect(_menu.visible, "menu opens on %s" % tile)
		var panel: Rect2 = _menu.get_node("%Panel").get_global_rect()
		expect(_main.get_viewport_rect().encloses(panel), "menu for %s is on screen: %s" % [tile, panel])
		expect(not panel.has_point(_tile_position(tile)), "menu for %s doesn't cover its tile" % tile)
		_menu.close()


func _test_back_closes_menu_and_keeps_game() -> void:
	await _open_game()
	await _tap_tile(TILE)
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	expect(not _menu.visible, "Back closes the menu")
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await process_frame
	expect(_main.game_screen != null, "Back doesn't throw the game away")


func _open_game(coins: int = 50) -> void:
	if _main:
		_main.free()
	_main = load("res://scenes/main.tscn").instantiate()
	_main.config.starting_coins = coins
	root.add_child(_main)
	_main.home.play_pressed.emit()
	await process_frame
	await process_frame
	_game = _main.game_screen.game
	_board = _main.game_screen.get_node("%BoardView")
	_menu = _main.game_screen.get_node("%TowerMenu")
	_button = _menu.get_node("%TowerButton")


func _tile_position(tile: Vector2i) -> Vector2:
	return _board.get_global_transform() * _board.tile_center(tile)


func _tap_tile(tile: Vector2i) -> void:
	await _tap(_tile_position(tile))


func _tap(at: Vector2) -> void:
	for pressed in [true, false]:
		Input.parse_input_event(_press(root.get_final_transform() * at, pressed))
		await process_frame
	await process_frame


func _press(at: Vector2, pressed: bool) -> InputEvent:
	if _by_touch:
		var touch := InputEventScreenTouch.new()
		touch.position = at
		touch.pressed = pressed
		return touch
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = at
	click.global_position = at
	click.pressed = pressed
	return click
