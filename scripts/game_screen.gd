class_name GameScreen
extends Control
## Shows one game and keeps its clock running.

signal finished(won: bool)

# The longest frame the game will play through. Without a cap, coming back from the
# background would skip the wave ahead by however long the app was away.
const MAX_FRAME_SECONDS := 0.25
const MARGIN := 8.0
const SPEEDS: Array[int] = [1, 2, 3, 4]  # fast forward choices, cycled by the speed button

var game: Game


var test_mode := false
var speed: int = 1  # how many seconds of game time pass per second


func setup(new_game: Game, is_test: bool = false) -> void:
	game = new_game
	test_mode = is_test
	game.changed.connect(_refresh)
	game.finished.connect(finished.emit)
	%BoardView.setup(game)
	%BoardView.tile_tapped.connect(_open_tower_menu)
	%BoardView.tower_tapped.connect(_open_tower_options)
	%TowerMenu.tower_chosen.connect(game.build_tower)
	%TowerMenu.upgrade_chosen.connect(game.upgrade_tower)
	%TowerMenu.sell_chosen.connect(game.sell_tower)
	%TowerMenu.targeting_chosen.connect(game.set_targeting)
	%StartButton.pressed.connect(game.start_wave)
	%SpeedButton.pressed.connect(_next_speed)
	if OS.has_feature("mobile"):
		_avoid_cutout()
	_refresh()


func _process(delta: float) -> void:
	# Cap first, then speed up, so a slow frame can't become a huge jump at 4x. The game runs in
	# fixed steps, so fast forward plays out exactly as it would at 1x.
	game.advance(minf(delta, MAX_FRAME_SECONDS) * speed)


## Height of the camera cutout in viewport units, wherever it is. The same space is left at
## the top and bottom, because turning the phone upside down moves the cutout to the other end.
static func screen_inset(safe_area: Rect2i, window_size: Vector2i, viewport_height: float) -> float:
	if not safe_area.has_area():
		return 0.0
	var inset := maxi(safe_area.position.y, window_size.y - safe_area.end.y)
	return maxf(0.0, inset * viewport_height / window_size.y)


func _next_speed() -> void:
	speed = SPEEDS[(SPEEDS.find(speed) + 1) % SPEEDS.size()]
	%SpeedButton.text = "%dx" % speed


func close_menu() -> void:
	%TowerMenu.close()


func _open_tower_menu(tile: Vector2i) -> void:
	var options: Array[Dictionary] = []
	for type in game.config.tower_types:
		options.append({type = type, name = game.config.tower_types[type].name,
			cost = game.tower_cost(type), affordable = game.can_afford_tower(type),
			icon = BoardView.TOWERS.get(type, BoardView.TOWERS.basic)})
	%TowerMenu.open_build(tile, _anchor(tile), options)


func _open_tower_options(tile: Vector2i) -> void:
	%TowerMenu.open_tower(tile, _anchor(tile), game.tower_at(tile).level + 1, game.upgrade_cost(tile),
		game.can_upgrade(tile), game.sell_value(tile), game.tower_at(tile).targeting,
		_aura_reach(game.tower_at(tile)))


## Half the width of the square an aura covers, in pixels, or 0 for other towers.
func _aura_reach(tower) -> float:
	if not game.is_aura(tower):
		return 0.0
	return (game.aura_range(tower) + 0.5) * BoardView.TILE_SIZE


func _anchor(tile: Vector2i) -> Vector2:
	var board: BoardView = %BoardView
	return board.get_global_transform() * board.tile_center(tile)


func _avoid_cutout() -> void:
	var inset := screen_inset(DisplayServer.get_display_safe_area(), DisplayServer.window_get_size(),
		get_viewport_rect().size.y)
	%Margins.add_theme_constant_override("margin_top", roundi(MARGIN + inset))
	%Margins.add_theme_constant_override("margin_bottom", roundi(MARGIN + inset))


func _refresh() -> void:
	%WaveLabel.text = "Wave %d/%d%s" % [game.wave, game.config.waves.size(), " (Test)" if test_mode else ""]
	%LivesLabel.text = "Lives %d" % game.lives
	%CoinsLabel.text = "Coins %d" % game.coins
	%StartButton.text = "Start wave %d" % game.wave
	%StartButton.visible = game.phase == Game.Phase.BUILDING
