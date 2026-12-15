class_name Board
extends RefCounted
## The grid of tiles: where towers stand, and the route creeps walk around them.

var start: Vector2i
var exit: Vector2i
var route: Array[Vector2i] = []

var _grid := AStarGrid2D.new()  # a solid point is a tile with a tower
var _distances: PackedFloat64Array  # distance walked on reaching each tile of the route


func _init(columns: int, rows: int) -> void:
	start = Vector2i(floori(columns / 2.0), 0)
	exit = Vector2i(start.x, rows - 1)
	_grid.region = Rect2i(0, 0, columns, rows)
	# Creeps cut across diagonally, but only when both tiles beside the cut are free. So they
	# can't squeeze between towers that touch at the corners.
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	_update_route()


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
	_update_route()
	return true


func remove_tower(tile: Vector2i) -> bool:
	if not has_tower(tile):
		return false
	_grid.set_point_solid(tile, false)
	_update_route()
	return true


## Distance from start to exit along the route. A diagonal step is about 1.41 tiles.
func route_length() -> float:
	return _distances[-1]


## Where a creep is after walking this many tiles, in tile units.
func position_at(distance: float) -> Vector2:
	var walked := clampf(distance, 0.0, route_length())
	var next := clampi(_distances.bsearch(walked), 1, route.size() - 1)
	var progress := inverse_lerp(_distances[next - 1], _distances[next], walked)
	return Vector2(route[next - 1]).lerp(Vector2(route[next]), progress)


func _update_route() -> void:
	route = _find_route()
	_distances = [0.0]
	for i in range(1, route.size()):
		_distances.append(_distances[-1] + Vector2(route[i - 1]).distance_to(route[i]))


func _find_route() -> Array[Vector2i]:
	return _grid.get_id_path(start, exit)
