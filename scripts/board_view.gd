class_name BoardView
extends Control
## Draws the board, towers, creeps and shots.

signal tile_tapped(tile: Vector2i)

const TILE_SIZE := 76
const SHOT_SECONDS := 0.1

const TOWER := preload("res://assets/tower.svg")
const CREEP := preload("res://assets/creep.svg")

const OPEN_COLOR := Color("4f9d5d")
const START_COLOR := Color("5aa9e6")
const EXIT_COLOR := Color("f4a259")
const SHOT_COLOR := Color("ffe08a")

var _game: Game
var _shots: Array[Dictionary] = []  # from, to, seconds_left


func setup(game: Game) -> void:
	_game = game
	custom_minimum_size = Vector2(game.config.columns, game.config.rows) * TILE_SIZE
	game.tower_fired.connect(_on_tower_fired)


func tile_center(tile: Vector2i) -> Vector2:
	return _to_pixels(tile)


func _process(delta: float) -> void:
	for shot in _shots:
		shot.seconds_left -= delta
	_shots = _shots.filter(func(shot: Dictionary) -> bool: return shot.seconds_left > 0.0)
	queue_redraw()


func _draw() -> void:
	if _game == null:
		return
	for y in _game.config.rows:
		for x in _game.config.columns:
			_draw_tile(Vector2i(x, y))
	for tower in _game.towers:
		_draw_sprite(TOWER, tower.tile)
	for creep in _game.creeps:
		_draw_sprite(CREEP, _game.board.position_at(creep.distance))
	for shot in _shots:
		var color := Color(SHOT_COLOR, shot.seconds_left / SHOT_SECONDS)
		draw_line(_to_pixels(shot.from), _to_pixels(shot.to), color, 6.0, true)


func _draw_tile(tile: Vector2i) -> void:
	var rect := Rect2(Vector2(tile) * TILE_SIZE, Vector2.ONE * TILE_SIZE)
	draw_rect(rect.grow(-1.5), _tile_color(tile))  # the gap shows as a grid line


func _tile_color(tile: Vector2i) -> Color:
	if tile == _game.board.start:
		return START_COLOR
	if tile == _game.board.exit:
		return EXIT_COLOR
	return OPEN_COLOR


func _draw_sprite(texture: Texture2D, at: Vector2) -> void:
	var size_px := Vector2.ONE * TILE_SIZE
	draw_texture_rect(texture, Rect2(_to_pixels(at) - size_px / 2.0, size_px), false)


## Center of a position in tile units, in this control's pixels.
func _to_pixels(at: Vector2) -> Vector2:
	return (at + Vector2(0.5, 0.5)) * TILE_SIZE


func _on_tower_fired(from: Vector2, to: Vector2) -> void:
	_shots.append({from = from, to = to, seconds_left = SHOT_SECONDS})
