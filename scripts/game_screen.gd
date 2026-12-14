class_name GameScreen
extends Control
## Shows one game and keeps its clock running.

signal finished(won: bool)

# The longest frame the game will play through. Without a cap, coming back from the
# background would skip the wave ahead by however long the app was away.
const MAX_FRAME_SECONDS := 0.25
const MARGIN := 16.0

var game: Game


func setup(new_game: Game) -> void:
	game = new_game
	game.changed.connect(_refresh)
	game.finished.connect(finished.emit)
	%BoardView.setup(game)
	%BoardView.tile_tapped.connect(_open_tower_menu)
	%TowerMenu.tower_chosen.connect(game.build_tower)
	%StartButton.pressed.connect(game.start_wave)
	if OS.has_feature("mobile"):
		_avoid_cutout()
	_refresh()


func _process(delta: float) -> void:
	game.advance(minf(delta, MAX_FRAME_SECONDS))


## Height of the camera cutout in viewport units, wherever it is. The same space is left at
## the top and bottom, because turning the phone upside down moves the cutout to the other end.
static func screen_inset(safe_area: Rect2i, window_size: Vector2i, viewport_height: float) -> float:
	if not safe_area.has_area():
		return 0.0
	var inset := maxi(safe_area.position.y, window_size.y - safe_area.end.y)
	return maxf(0.0, inset * viewport_height / window_size.y)


func close_menu() -> void:
	%TowerMenu.close()


func _open_tower_menu(tile: Vector2i) -> void:
	var board: BoardView = %BoardView
	var anchor := board.get_global_transform() * board.tile_center(tile)
	%TowerMenu.open(tile, anchor, game.config.tower_cost, game.can_afford_tower())


func _avoid_cutout() -> void:
	var inset := screen_inset(DisplayServer.get_display_safe_area(), DisplayServer.window_get_size(),
		get_viewport_rect().size.y)
	%Margins.add_theme_constant_override("margin_top", roundi(MARGIN + inset))
	%Margins.add_theme_constant_override("margin_bottom", roundi(MARGIN + inset))


func _refresh() -> void:
	%WaveLabel.text = "Wave %d/%d" % [game.wave, game.config.waves.size()]
	%LivesLabel.text = "Lives %d" % game.lives
	%CoinsLabel.text = "Coins %d" % game.coins
	%StartButton.text = "Start wave %d" % game.wave
	%StartButton.visible = game.phase == Game.Phase.BUILDING
