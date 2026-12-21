extends "res://tests/support/headless_test.gd"
## Taps go through the real input path, as a mouse and as a finger. A finger reaches the game
## twice, as a touch and as an emulated click, so the two can behave differently.

const TILE := Vector2i(0, 3)

var _by_touch := false
var _main: Control
var _game: Game
var _board: BoardView
var _menu: TowerMenu
var _upgrade: Button
var _sell: Button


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
	await _test_tapping_tower_offers_upgrade_and_sell()
	await _test_upgrading_by_tap()
	await _test_selling_by_tap()
	await _test_max_level_cannot_upgrade()
	await _test_unaffordable_upgrade_is_disabled()
	await _test_towers_cannot_be_tapped_during_wave()
	await _test_menu_lists_every_type()
	await _test_tower_menu_shows_its_targeting()
	await _test_choosing_a_targeting_mode()
	await _test_aura_menu_shows_range_not_targeting()
	await _test_tapping_a_tower_never_upgrades_it()


func _test_tap_opens_menu() -> void:
	await _open_game()
	expect(not _menu.visible, "menu starts closed")
	await _tap_tile(TILE)
	expect(_menu.visible, "tapping an open tile opens the menu")
	expect(_build_button().text.contains("10"), "the price is shown")
	expect(_build_button().icon == BoardView.TOWERS.basic, "the tower's picture is shown")
	expect_eq(_build_button().size.y, _upgrade.custom_minimum_size.y, "same height as the other menu buttons")


func _test_buying_builds_tower() -> void:
	await _open_game()
	await _tap_tile(TILE)
	await _tap(_build_button().get_global_rect().get_center())
	expect(_game.board.has_tower(TILE), "tower is on the tapped tile")
	expect_eq(_game.coins, 40, "tower is paid for")
	expect(not _menu.visible, "menu closes after buying")


func _test_double_tap_buys_once() -> void:
	await _open_game()
	await _tap_tile(TILE)
	var at := _build_button().get_global_rect().get_center()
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
	expect(_build_button().disabled, "tower is disabled")
	await _tap(_build_button().get_global_rect().get_center())
	expect_eq(_game.towers.size(), 0, "nothing is built")


func _test_blocked_tile_is_grey_and_dead() -> void:
	await _open_game(100)
	for x in 10:
		_game.build_tower(Vector2i(x, 5))
	expect(_board.is_greyed(Vector2i(10, 5)), "the last gap is grey")
	expect(not _board.is_greyed(Vector2i(0, 7)), "other tiles aren't")
	expect(not _board.is_greyed(Vector2i(0, 5)), "tower tiles aren't")
	await _tap_tile(Vector2i(10, 5))
	expect(not _menu.visible, "a grey tile can't be tapped")
	await _tap_tile(Vector2i(0, 5))
	expect(_menu.visible and _build_button() == null, "a tower tile offers no building")
	_menu.close()
	await _tap_tile(_game.board.start)
	expect(not _menu.visible, "the start can't be tapped")


func _test_no_building_during_wave() -> void:
	await _open_game(100)
	for x in 10:
		_game.build_tower(Vector2i(x, 5))
	_game.start_wave()
	expect(not _board.is_greyed(Vector2i(10, 5)), "nothing is grey during a wave")
	await _tap_tile(TILE)
	expect(not _menu.visible, "tiles can't be tapped during a wave")


func _test_menu_stays_on_screen() -> void:
	await _open_game()
	for tile in [Vector2i(0, 0), Vector2i(8, 0), Vector2i(0, 14), Vector2i(8, 14)]:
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


func _test_tapping_tower_offers_upgrade_and_sell() -> void:
	await _open_game()
	_game.build_tower(TILE)
	await _tap_tile(TILE)
	expect(_menu.visible, "tapping a tower opens the menu")
	expect(_build_button() == null, "no build button on a tower")
	expect(_upgrade.visible and _sell.visible, "upgrade and sell are offered")
	expect(_upgrade.text.contains("2") and _upgrade.text.contains("15"), "upgrade shows level 2 and its price: %s" % _upgrade.text)
	expect(_sell.text.contains("5"), "sell shows the refund: %s" % _sell.text)
	await _tap_tile(Vector2i(8, 9))
	await _tap_tile(Vector2i(1, 3))
	expect(_build_button() != null and not _upgrade.visible and not _sell.visible, "an empty tile only offers building")


func _test_upgrading_by_tap() -> void:
	await _open_game()
	_game.build_tower(TILE)
	await _tap_tile(TILE)
	await _tap(_upgrade.get_global_rect().get_center())
	expect_eq(_game.tower_at(TILE).level, 2, "upgraded")
	expect_eq(_game.coins, 25, "paid 10 + 15 out of 50")
	expect(not _menu.visible, "menu closes")


func _test_selling_by_tap() -> void:
	await _open_game(100)
	for x in 10:
		_game.build_tower(Vector2i(x, 5))
	expect(_board.is_greyed(Vector2i(10, 5)), "the gap is grey while the wall stands")
	await _tap_tile(Vector2i(0, 5))
	await _tap(_sell.get_global_rect().get_center())
	expect(not _game.board.has_tower(Vector2i(0, 5)), "sold")
	expect_eq(_game.coins, 5, "100 - 100 + 5")
	expect(not _board.is_greyed(Vector2i(10, 5)), "selling part of the wall frees the gap")


func _test_max_level_cannot_upgrade() -> void:
	await _open_game(100)
	_game.build_tower(TILE)
	_game.upgrade_tower(TILE)
	_game.upgrade_tower(TILE)
	await _tap_tile(TILE)
	expect(_upgrade.disabled, "upgrade disabled at max level")
	expect(_upgrade.text.to_lower().contains("max"), "says max level: %s" % _upgrade.text)
	await _tap(_upgrade.get_global_rect().get_center())
	expect_eq(_game.coins, 55, "nothing charged")


func _test_unaffordable_upgrade_is_disabled() -> void:
	await _open_game(20)
	_game.build_tower(TILE)
	await _tap_tile(TILE)
	expect(_upgrade.disabled, "can't afford 15 with 10")
	expect(not _sell.disabled, "selling is always possible")
	await _tap(_upgrade.get_global_rect().get_center())
	expect_eq(_game.tower_at(TILE).level, 1, "not upgraded")


func _test_towers_cannot_be_tapped_during_wave() -> void:
	await _open_game()
	_game.build_tower(TILE)
	_game.start_wave()
	await _tap_tile(TILE)
	expect(not _menu.visible, "no menu during a wave")


func _test_menu_lists_every_type() -> void:
	var types := GameConfig.new().tower_types.keys()
	expect_eq(types.size(), 7, "seven tower types")
	await _open_game(1000)
	for tile in [Vector2i(0, 0), Vector2i(10, 0), Vector2i(0, 16), Vector2i(10, 16), Vector2i(5, 8)]:
		await _tap_tile(tile)
		expect(_menu.visible, "menu opens on %s" % tile)
		for type in types:
			var button := _menu.build_button(type)
			expect(button != null, "%s is listed on %s" % [type, tile])
			if button:
				expect(_main.get_viewport_rect().encloses(button.get_global_rect()),
					"%s button on screen for %s: %s" % [type, tile, button.get_global_rect()])
				expect(button.size.y >= 72.0, "%s button tall enough to tap: %s" % [type, button.size.y])
		_menu.close()
	await _tap_tile(Vector2i(0, 3))
	await _tap(_menu.build_button(types[2]).get_global_rect().get_center())
	expect_eq(_game.tower_at(Vector2i(0, 3)).type, types[2], "tapping the third button builds that type")


func _test_tower_menu_shows_its_targeting() -> void:
	await _open_game()
	_game.build_tower(TILE)
	await _tap_tile(TILE)
	for mode in Game.Targeting.values():
		var button: Button = _menu.targeting_button(mode)
		expect(button != null and button.is_visible_in_tree(), "mode %d offered" % mode)
		if button:
			expect_eq(button.button_pressed, mode == Game.Targeting.FIRST, "only First highlighted (mode %d)" % mode)
			expect(_main.get_viewport_rect().encloses(button.get_global_rect()), "mode %d button on screen" % mode)
	_menu.close()
	await _tap_tile(Vector2i(1, 3))
	expect(not _menu.targeting_button(Game.Targeting.FIRST).is_visible_in_tree(), "no modes when building")


func _test_choosing_a_targeting_mode() -> void:
	await _open_game()
	_game.build_tower(TILE)
	await _tap_tile(TILE)
	await _tap(_menu.targeting_button(Game.Targeting.WEAK).get_global_rect().get_center())
	expect_eq(_game.tower_at(TILE).targeting, Game.Targeting.WEAK, "tower switched to Weak")
	expect(_menu.visible, "menu stays open")
	expect(_menu.targeting_button(Game.Targeting.WEAK).button_pressed, "Weak highlighted")
	expect(not _menu.targeting_button(Game.Targeting.FIRST).button_pressed, "First no longer highlighted")
	_menu.close()
	await _tap_tile(TILE)
	expect(_menu.targeting_button(Game.Targeting.WEAK).button_pressed, "reopening shows the saved mode")
	_menu.close()
	_game.build_tower(Vector2i(2, 3))
	await _tap_tile(Vector2i(2, 3))
	var highlighted := Game.Targeting.values().filter(func(mode: int) -> bool:
		return _menu.targeting_button(mode).button_pressed)
	expect_eq(highlighted, [Game.Targeting.FIRST], "another tower shows only its own mode")


func _test_aura_menu_shows_range_not_targeting() -> void:
	await _open_game(1000)
	_game.build_tower(TILE, "speed_aura")
	await _tap_tile(TILE)
	expect(_menu.visible and _upgrade.visible and _sell.visible, "aura can be upgraded and sold")
	expect(not _menu.targeting_button(Game.Targeting.FIRST).is_visible_in_tree(), "no targeting for an aura")
	expect_eq(_menu.ring_radius, 2.5 * BoardView.TILE_SIZE, "range square reaches the outer edge of the 5 x 5 area")
	_menu.close()
	_game.build_tower(Vector2i(2, 3))
	await _tap_tile(Vector2i(2, 3))
	expect_eq(_menu.ring_radius, 0.0, "no ring for an attacking tower")


## A tap only opens the menu. Upgrading takes a second tap on the Upgrade button.
func _test_tapping_a_tower_never_upgrades_it() -> void:
	for type in GameConfig.new().tower_types:
		for tile in [TILE, Vector2i(5, 9), Vector2i(8, 15), Vector2i(2, 0)]:
			await _open_game(1000)
			if not _game.build_tower(tile, type):
				continue
			await _tap_tile(tile)
			expect(_menu.visible, "%s on %s: tap opens the menu" % [type, tile])
			expect_eq(_game.tower_at(tile).level, 1, "%s on %s: tap didn't upgrade" % [type, tile])
			var panel: Rect2 = _menu.get_node("%Panel").get_global_rect()
			expect(not panel.has_point(_tile_position(tile)), "%s on %s: menu doesn't cover the tower: %s" % [type, tile, panel])


func _build_button() -> Button:
	return _menu.build_button("basic")


## extra_types adds test tower types (basic tower behavior, price 20) after the real ones.
func _open_game(coins: int = 50, extra_types: Array = []) -> void:
	if _main:
		_main.free()
	_main = load("res://scenes/main.tscn").instantiate()
	_main.config.starting_coins = coins
	for type in extra_types:
		var levels: Array[TowerLevel] = [TowerLevel.new(20, 10, 1.0)]
		_main.config.tower_types[type] = TowerType.new(type.to_upper(), 1.5, levels)
	root.add_child(_main)
	_main.home.play_pressed.emit()
	await process_frame
	await process_frame
	_game = _main.game_screen.game
	for type in extra_types:
		_game.tower_classes[type] = BasicTower
	_board = _main.game_screen.get_node("%BoardView")
	_menu = _main.game_screen.get_node("%TowerMenu")
	_upgrade = _menu.get_node("%UpgradeButton")
	_sell = _menu.get_node("%SellButton")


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
