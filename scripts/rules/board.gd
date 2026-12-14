class_name Board
extends RefCounted
## The grid of tiles: where towers stand, and the route creeps walk around them.

var start: Vector2i
var exit: Vector2i
var route: Array[Vector2i] = []

var _grid := AStarGrid2D.new()  # a solid point is a tile with a tower


func _init(columns: int, rows: int) -> void:
	start = Vector2i(floori(columns / 2.0), 0)
	exit = Vector2i(start.x, rows - 1)
	_grid.region = Rect2i(0, 0, columns, rows)
	# No diagonals, so creeps can't squeeze between towers that touch at the corners.
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	_grid.update()
	route = _find_route()


func is_inside(tile: Vector2i) -> bool:
	return _grid.region.has_point(tile)


func has_tower(tile: Vector2i) -> bool:
	return is_inside(tile) and _grid.is_point_solid(tile)


func is_open(tile: Vector2i) -> bool:
	return is_inside(tile) and not has_tower(tile) and tile != start and tile != exit


## True if a tower can go here and creeps would still have a way through.
func can_build(tile: Vector2i) -> bool:
	if not is_open(tile):
		return false
	# A tile off the current route can't block it, so only route tiles need a search.
	if not route.has(tile):
		return true
	_grid.set_point_solid(tile, true)
	var still_reachable := not _find_route().is_empty()
	_grid.set_point_solid(tile, false)
	return still_reachable


func add_tower(tile: Vector2i) -> bool:
	if not can_build(tile):
		return false
	_grid.set_point_solid(tile, true)
	route = _find_route()
	return true


## Tiles walked from start to exit.
func route_length() -> float:
	return route.size() - 1.0


## Where a creep is after walking this many tiles, in tile units.
func position_at(distance: float) -> Vector2:
	var walked := clampf(distance, 0.0, route_length())
	var from := mini(floori(walked), route.size() - 2)
	return Vector2(route[from]).lerp(Vector2(route[from + 1]), walked - from)


func _find_route() -> Array[Vector2i]:
	return _grid.get_id_path(start, exit)
