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
	await _test_test_mode_starts_rich()
	await _test_wave_4_setup_button()
	await _test_fast_forward()
	_test_every_type_can_be_drawn()
	_test_turrets_turn_to_their_last_target()
	_test_laser_turret_tracks_its_creep()
	_test_bombs_fly_from_cannon_to_landing()
	_test_buffed_towers_show_badges()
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


func _test_test_mode_starts_rich() -> void:
	await _open()
	var toggle: Button = _main.home.get_node("%TestMode")
	var play: Button = _main.home.get_node("%PlayButton")
	expect(toggle.toggle_mode, "an on/off button")
	expect(toggle.size.y < play.size.y and toggle.size.x <= play.size.x, "smaller than Play: %s vs %s" % [toggle.size, play.size])
	expect(toggle.get_global_rect().position.y > play.get_global_rect().end.y, "under Play")
	expect(not toggle.button_pressed, "off by default")
	toggle.button_pressed = true
	await _play()
	expect_eq(_main.game_screen.game.coins, 10000, "test mode starts with 10,000 coins")
	expect(_text("%WaveLabel").contains("Test"), "the game says it's test mode: %s" % _text("%WaveLabel"))
	_play_wave()
	await process_frame
	expect(toggle.button_pressed, "still on for the next game")
	toggle.button_pressed = false
	await _play()
	expect_eq(_main.game_screen.game.coins, GameConfig.new().starting_coins, "normal coins with it off")
	expect(not _text("%WaveLabel").contains("Test"), "no test label in a normal game")
	expect_eq(_main.config.starting_coins, GameConfig.new().starting_coins, "test mode never changes the real settings")


func _test_wave_4_setup_button() -> void:
	await _open()
	var button: Button = _main.home.get_node("%Wave4Setup")
	expect(button.is_visible_in_tree(), "on the home screen")
	button.pressed.emit()
	await process_frame
	await process_frame
	expect(_main.game_screen != null, "starts a game")
	expect_eq(_main.game_screen.game.towers.size(), 13, "with the saved towers")
	expect(_text("%WaveLabel").begins_with("Wave 4/"), "at wave 4: %s" % _text("%WaveLabel"))
	expect_eq(_text("%CoinsLabel"), "Coins 30", "with 30 coins")
	expect_eq(_text("%StartButton"), "Start wave 4", "ready to start wave 4")


func _test_fast_forward() -> void:
	await _open([1, 1, 1])
	await _play()
	var speed: Button = _main.game_screen.get_node("%SpeedButton")
	expect_eq(speed.text, "1x", "starts at normal speed")
	var labels: Array[String] = []
	for i in 4:
		speed.pressed.emit()
		labels.append(speed.text)
	expect_eq(labels, ["2x", "3x", "4x", "1x"] as Array[String], "cycles through the speeds")
	speed.pressed.emit()
	speed.pressed.emit()  # 3x
	var game: Game = _main.game_screen.game
	game.start_wave()
	expect(speed.is_visible_in_tree(), "still there during a wave")
	_main.game_screen._process(0.1)
	expect(absf(game.creeps[0].distance - 2.0 * 0.3) < 0.05, "0.1 s of frame time plays 0.3 s of game: %f" % game.creeps[0].distance)
	speed.pressed.emit()  # 4x
	var before: float = game.creeps[0].distance
	_main.game_screen._process(60.0)
	expect(absf(game.creeps[0].distance - before - 2.0 * GameScreen.MAX_FRAME_SECONDS * 4.0) < 0.05,
		"a long frame is still capped, then sped up")
	_play_wave()
	await process_frame
	await _play()
	expect_eq(_main.game_screen.get_node("%SpeedButton").text, "1x", "a new game starts at 1x")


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
		expect(BoardView.BASES.has(type) and BoardView.TURRETS.has(type), "%s has a base and a turret" % type)


func _test_turrets_turn_to_their_last_target() -> void:
	var game := _rules_game()
	game.build_tower(Vector2i(6, 6), "railgun")
	var view := BoardView.new()
	view.setup(game)
	var tower = game.tower_at(Vector2i(6, 6))
	expect(is_equal_approx(view.turret_angle(tower), BoardView.UP), "turrets start pointing up")
	game.tower_attacked.emit("railgun", Vector2(6, 6), Vector2(4, 6), 1.0)  # a target to the left
	view._process(0.02)
	var turning := view.turret_angle(tower)
	expect(not is_equal_approx(turning, BoardView.UP) and not is_equal_approx(turning, PI), "turns gradually: %f" % turning)
	for i in 60:
		view._process(0.02)
	expect(absf(angle_difference(view.turret_angle(tower), PI)) < 0.01, "ends up facing the target: %f" % view.turret_angle(tower))
	view.free()


func _test_laser_turret_tracks_its_creep() -> void:
	var game := _rules_game()
	game.config.creep_types.normal.speed = 1.0
	game.build_tower(Vector2i(6, 6), "laser")
	game.start_wave()
	var view := BoardView.new()
	view.setup(game)
	var tower = game.tower_at(Vector2i(6, 6))
	game.advance(5.0)  # the creep walks down past the laser
	for i in 60:
		view._process(0.02)
	var beams := view.laser_beams()
	expect(beams.size() == 1, "locked on")
	if beams.size() == 1:
		var aim: float = (beams[0].to - beams[0].from).angle()
		expect(absf(angle_difference(view.turret_angle(tower), aim)) < 0.05, "turret points along the beam")
	view.free()


func _test_bombs_fly_from_cannon_to_landing() -> void:
	var game := _rules_game()
	var view := BoardView.new()
	view.setup(game)
	var bomb := Bomb.new(Vector2(6, 6), Vector2(4, 2), 0.5, 10, 2.0)
	game.bombs.append(bomb)
	expect(view.bomb_spot(bomb).is_equal_approx(Vector2(6, 6)), "starts at the cannon")
	bomb.time_left = 0.25
	var middle := view.bomb_spot(bomb)
	expect(is_equal_approx(middle.x, 5.0) and middle.y < 4.0, "halfway across, lifted into an arc: %s" % middle)
	bomb.time_left = 0.0
	expect(view.bomb_spot(bomb).is_equal_approx(Vector2(4, 2)), "lands on its spot")
	view.free()


func _test_buffed_towers_show_badges() -> void:
	var game := _rules_game()
	game.build_tower(Vector2i(6, 6), "basic")
	game.build_tower(Vector2i(9, 9), "basic")  # 3 squares down from the damage aura
	game.build_tower(Vector2i(7, 6), "speed_aura")
	game.build_tower(Vector2i(6, 7), "damage_aura")
	var view := BoardView.new()
	view.setup(game)
	expect_eq(view.badges_for(game.tower_at(Vector2i(6, 6))), ["speed", "damage"], "both buffs shown")
	expect_eq(view.badges_for(game.tower_at(Vector2i(9, 9))), [], "out of range: no badge")
	expect_eq(view.badges_for(game.tower_at(Vector2i(7, 6))), [], "auras themselves get no badge")
	view.free()


func _rules_game() -> Game:
	var config := GameConfig.new()
	config.starting_coins = 1000
	config.waves = normal_waves([1, 1])
	config.creep_types.normal.hp = 100000
	return Game.new(config)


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
