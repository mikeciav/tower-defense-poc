extends "res://tests/support/headless_test.gd"

var _main: Control


func run_tests() -> void:
	await _test_opens_on_home()
	await _test_play_shows_hud()
	await _test_start_button_hides_during_wave()
	await _test_loss_returns_home()
	await _test_win_returns_home()
	await _test_second_game_is_fresh()
	await _test_long_frame_is_capped()
	await _test_board_fits_on_screen()
	_test_every_type_can_be_drawn()
	_test_screen_inset()


func _test_opens_on_home() -> void:
	await _open()
	expect_eq(_main.home.get_node("%Title").text, "Tower Defense", "title")
	expect(_main.home.get_node("%PlayButton").is_visible_in_tree(), "Play is visible")
	expect(not _main.home.get_node("%Result").visible, "no result before the first game")
	expect(_main.game_screen == null, "no game yet")


func _test_play_shows_hud() -> void:
	await _open()
	await _play()
	expect(not _main.home.visible, "home is hidden")
	expect_eq(_text("%WaveLabel"), "Wave 1/5", "wave label")
	expect_eq(_text("%LivesLabel"), "Lives 5", "lives label")
	expect_eq(_text("%CoinsLabel"), "Coins 70", "coins label")
	expect_eq(_text("%StartButton"), "Start wave 1", "start button")


func _test_start_button_hides_during_wave() -> void:
	await _open([1, 1, 1])
	await _play()
	var button: Button = _main.game_screen.get_node("%StartButton")
	button.pressed.emit()
	expect_eq(_main.game_screen.game.phase, Game.Phase.WAVE, "button starts the wave")
	expect(not button.visible, "hidden during the wave")
	_main.game_screen.game.advance(60.0)
	expect(button.visible, "back after the round")
	expect_eq(button.text, "Start wave 2", "next wave")
	expect_eq(_text("%WaveLabel"), "Wave 2/3", "wave label moves on")
	expect_eq(_text("%LivesLabel"), "Lives 4", "lives label updates")
	expect_eq(_text("%CoinsLabel"), "Coins 100", "coins label updates")


func _test_loss_returns_home() -> void:
	await _open()
	await _play()
	_play_wave()
	await process_frame
	_expect_home_with("You lost")


func _test_win_returns_home() -> void:
	await _open([1, 1, 1])
	await _play()
	for i in 3:
		_play_wave()
	await process_frame
	_expect_home_with("You won!")


func _test_second_game_is_fresh() -> void:
	await _open()
	await _play()
	var first: Game = _main.game_screen.game
	first.build_tower(Vector2i(0, 3))
	_play_wave()
	await process_frame
	await _play()
	var second: Game = _main.game_screen.game
	expect(second != first, "a new game object")
	first.advance(60.0)
	first.changed.emit()
	first.finished.emit(true)
	expect(_main.game_screen != null, "the old game can't end the new one")
	expect_eq(second.towers.size(), 0, "no towers carried over")
	expect_eq(_text("%WaveLabel"), "Wave 1/5", "wave reset")
	expect_eq(_text("%LivesLabel"), "Lives 5", "lives reset")
	expect_eq(_text("%CoinsLabel"), "Coins 70", "coins reset")


func _test_long_frame_is_capped() -> void:
	await _open()
	await _play()
	var game: Game = _main.game_screen.game
	game.start_wave()
	_main.game_screen._process(60.0)
	expect_eq(game.lives, 5, "a long frame costs no lives")
	expect_eq(game.phase, Game.Phase.WAVE, "the wave is still running")


func _test_board_fits_on_screen() -> void:
	await _open()
	await _play()
	var board: Rect2 = _main.game_screen.get_node("%BoardView").get_global_rect()
	var start: Rect2 = _main.game_screen.get_node("%StartButton").get_global_rect()
	var hud: Rect2 = _main.game_screen.get_node("%WaveLabel").get_global_rect()
	expect(_main.get_viewport_rect().encloses(board), "board fits on a 720x1280 screen: %s" % board)
	expect(not board.intersects(start), "board clears the start button")
	expect(not board.intersects(hud), "board clears the top bar")
	expect_eq(board.size, Vector2(11 * 64, 17 * 64), "11 x 17 squares of 64")
	var design_width: float = ProjectSettings.get_setting("display/window/size/viewport_width")
	expect(board.size.x >= design_width - 20.0, "board fills the 720 design width: %s" % board)


func _test_every_type_can_be_drawn() -> void:
	for type in GameConfig.new().tower_types:
		expect(BoardView.TOWERS.has(type), "%s has a picture" % type)
		expect(BoardView.EFFECTS.has(type), "%s has an attack effect" % type)


func _test_screen_inset() -> void:
	var window := Vector2i(1080, 2400)
	expect_eq(GameScreen.screen_inset(Rect2i(0, 120, 1080, 2280), window, 1600.0), 80.0, "cutout at the top")
	expect_eq(GameScreen.screen_inset(Rect2i(0, 0, 1080, 2280), window, 1600.0), 80.0, "cutout at the bottom")
	expect_eq(GameScreen.screen_inset(Rect2i(), window, 1600.0), 0.0, "no safe area reported")


func _open(waves: Array[int] = [5, 8, 12, 12, 12]) -> void:
	if _main:
		_main.free()
	_main = load("res://scenes/main.tscn").instantiate()
	_main.config.waves = normal_waves(waves)
	root.add_child(_main)
	await process_frame
	await process_frame


func _play() -> void:
	_main.home.get_node("%PlayButton").pressed.emit()
	await process_frame
	await process_frame


func _play_wave() -> void:
	var game: Game = _main.game_screen.game
	game.start_wave()
	game.advance(60.0)


func _text(node: String) -> String:
	return _main.game_screen.get_node(node).text


func _expect_home_with(result: String) -> void:
	expect(_main.home.visible, "home is showing")
	expect(_main.game_screen == null, "game screen is gone")
	expect(_main.home.get_node("%Result").visible, "result is showing")
	expect_eq(_main.home.get_node("%Result").text, result, "result text")
