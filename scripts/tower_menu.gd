class_name TowerMenu
extends Control
## Pop-up menu for building on an empty tile, or upgrading and selling a tower. While open it
## covers the whole screen, so a tap outside the panel closes it and reaches nothing else.

signal tower_chosen(tile: Vector2i)
signal upgrade_chosen(tile: Vector2i)
signal sell_chosen(tile: Vector2i)

const GAP := 8.0  # between the panel, the tile and the screen edge

var _tile: Vector2i
var _anchor: Vector2


func _ready() -> void:
	%TowerButton.pressed.connect(_choose.bind(tower_chosen))
	%UpgradeButton.pressed.connect(_choose.bind(upgrade_chosen))
	%SellButton.pressed.connect(_choose.bind(sell_chosen))


## For an empty tile. anchor is the center of the tapped tile, in global coordinates.
func open_build(tile: Vector2i, anchor: Vector2, cost: int, affordable: bool) -> void:
	%TowerButton.text = "Tower - %d coins" % cost
	%TowerButton.disabled = not affordable
	_open(tile, anchor, [%TowerButton])


## For a tile with a tower. upgrade_cost is -1 at max level.
func open_tower(tile: Vector2i, anchor: Vector2, next_level: int, upgrade_cost: int, affordable: bool,
		refund: int) -> void:
	if upgrade_cost == -1:
		%UpgradeButton.text = "Max level"
	else:
		%UpgradeButton.text = "Upgrade to level %d - %d coins" % [next_level, upgrade_cost]
	%UpgradeButton.disabled = upgrade_cost == -1 or not affordable
	%SellButton.text = "Sell - %d coins back" % refund
	_open(tile, anchor, [%UpgradeButton, %SellButton])


func _open(tile: Vector2i, anchor: Vector2, buttons: Array) -> void:
	_tile = tile
	_anchor = anchor
	for button in [%TowerButton, %UpgradeButton, %SellButton]:
		button.visible = buttons.has(button)
	show()
	_place_panel()
	queue_redraw()


func close() -> void:
	hide()


func _gui_input(event: InputEvent) -> void:
	# Close when the finger lifts, not when it lands. A tap arrives as a click and then again
	# as a touch, so closing on the press would let the touch half press a button underneath.
	var click := event as InputEventMouseButton
	if click and not click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		close()


func _draw() -> void:
	var tile_size := Vector2.ONE * BoardView.TILE_SIZE
	draw_rect(Rect2(_anchor - tile_size / 2.0, tile_size), Color.WHITE, false, 4.0)


## Above the tile, or below it when there's no room above.
func _place_panel() -> void:
	var panel: Control = %Panel
	panel.reset_size()
	var offset := BoardView.TILE_SIZE / 2.0 + GAP
	var top := _anchor.y - offset - panel.size.y
	if top < GAP:
		top = _anchor.y + offset
	var left := clampf(_anchor.x - panel.size.x / 2.0, GAP, size.x - panel.size.x - GAP)
	panel.position = Vector2(left, top)


func _choose(chosen: Signal) -> void:
	close()
	chosen.emit(_tile)
