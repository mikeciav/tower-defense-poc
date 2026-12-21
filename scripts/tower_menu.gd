class_name TowerMenu
extends Control
## Pop-up menu for building on an empty tile, or upgrading and selling a tower. While open it
## covers the whole screen, so a tap outside the panel closes it and reaches nothing else.

signal tower_chosen(tile: Vector2i, type: String)
signal upgrade_chosen(tile: Vector2i)
signal sell_chosen(tile: Vector2i)
signal targeting_chosen(tile: Vector2i, mode: Game.Targeting)

const GAP := 8.0  # between the panel, the tile and the screen edge
const BUTTON_HEIGHT := 96.0  # same as the Upgrade and Sell buttons
const TARGETING_NAMES := {  # button text for each Game.Targeting mode
	Game.Targeting.FIRST: "First",
	Game.Targeting.LAST: "Last",
	Game.Targeting.STRONG: "Strong",
	Game.Targeting.WEAK: "Weak",
	Game.Targeting.CLOSE: "Close",
	Game.Targeting.FAR: "Far",
}
const HIGHLIGHT := Color("ffd166")

var ring_radius := 0.0  # pixels: half the width of the square an aura covers, drawn while open
var _tile: Vector2i
var _anchor: Vector2


func _ready() -> void:
	%UpgradeButton.pressed.connect(_choose.bind(upgrade_chosen))
	%SellButton.pressed.connect(_choose.bind(sell_chosen))
	# One toggle button per mode; the group keeps exactly one of them highlighted.
	var group := ButtonGroup.new()
	var highlighted := StyleBoxFlat.new()
	highlighted.bg_color = HIGHLIGHT
	highlighted.set_corner_radius_all(8)
	for mode in TARGETING_NAMES:
		var button := Button.new()
		button.text = TARGETING_NAMES[mode]
		button.toggle_mode = true
		button.button_group = group
		button.custom_minimum_size = Vector2(128, 80)
		button.add_theme_font_size_override("font_size", 28)
		button.add_theme_stylebox_override("pressed", highlighted)
		button.add_theme_stylebox_override("hover_pressed", highlighted)
		button.add_theme_color_override("font_pressed_color", Color.BLACK)
		button.add_theme_color_override("font_hover_pressed_color", Color.BLACK)
		button.set_meta("mode", mode)
		button.pressed.connect(func() -> void: targeting_chosen.emit(_tile, mode))
		%TargetingGrid.add_child(button)


## For an empty tile: one button per tower type. Each option is {type, name, cost, affordable, icon}.
## anchor is the center of the tapped tile, in global coordinates.
func open_build(tile: Vector2i, anchor: Vector2, options: Array[Dictionary]) -> void:
	for old in %BuildButtons.get_children():
		%BuildButtons.remove_child(old)
		old.queue_free()
	for option in options:
		var button := Button.new()
		button.text = "%s\n%d coins" % [option.name, option.cost]  # two lines, so two columns fit
		button.disabled = not option.affordable
		button.icon = option.icon
		button.add_theme_constant_override("icon_max_width", 64)
		button.custom_minimum_size = Vector2(0, BUTTON_HEIGHT)
		button.add_theme_font_size_override("font_size", 28)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.set_meta("type", option.type)
		button.pressed.connect(_choose_tower.bind(option.type))
		%BuildButtons.add_child(button)
	ring_radius = 0.0
	_open(tile, anchor, [%BuildButtons])


## The button for a targeting mode. Changing the mode leaves the menu open.
func targeting_button(mode: Game.Targeting) -> Button:
	for button in %TargetingGrid.get_children():
		if button.get_meta("mode") == mode:
			return button
	return null


## The build button for a tower type while the build menu is open, or null.
func build_button(type: String) -> Button:
	if not visible or not %BuildButtons.visible:
		return null
	for button in %BuildButtons.get_children():
		if button.get_meta("type") == type and not button.is_queued_for_deletion():
			return button
	return null


## For a tile with a tower. upgrade_cost is -1 at max level.
func open_tower(tile: Vector2i, anchor: Vector2, next_level: int, upgrade_cost: int, affordable: bool,
		refund: int, targeting: Game.Targeting, aura_radius: float = 0.0) -> void:
	ring_radius = aura_radius
	for button in %TargetingGrid.get_children():  # set every one: the group only updates on taps
		button.set_pressed_no_signal(button.get_meta("mode") == targeting)
	if upgrade_cost == -1:
		%UpgradeButton.text = "Max level"
	else:
		%UpgradeButton.text = "Upgrade to level %d - %d coins" % [next_level, upgrade_cost]
	%UpgradeButton.disabled = upgrade_cost == -1 or not affordable
	%SellButton.text = "Sell - %d coins back" % refund
	var parts := [%UpgradeButton, %SellButton] if aura_radius > 0.0 else [%TargetingGrid, %UpgradeButton, %SellButton]
	_open(tile, anchor, parts)


func _open(tile: Vector2i, anchor: Vector2, buttons: Array) -> void:
	_tile = tile
	_anchor = anchor
	for part in [%BuildButtons, %TargetingGrid, %UpgradeButton, %SellButton]:
		part.visible = buttons.has(part)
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
	if ring_radius > 0.0:
		var area := Rect2(_anchor - Vector2.ONE * ring_radius, Vector2.ONE * ring_radius * 2.0)
		draw_rect(area, Color(1, 1, 1, 0.12))
		draw_rect(area, Color(1, 1, 1, 0.8), false, 3.0)


## Above the tile, or below it when there's no room above.
func _place_panel() -> void:
	var panel: Control = %Panel
	panel.reset_size()
	var offset := BoardView.TILE_SIZE / 2.0 + GAP
	var top := _anchor.y - offset - panel.size.y
	if top < GAP:
		top = _anchor.y + offset
	# Never off screen, even if a very tall menu has to cover the tile to fit.
	top = clampf(top, GAP, maxf(GAP, size.y - panel.size.y - GAP))
	var left := clampf(_anchor.x - panel.size.x / 2.0, GAP, size.x - panel.size.x - GAP)
	panel.position = Vector2(left, top)


func _choose(chosen: Signal) -> void:
	close()
	chosen.emit(_tile)


func _choose_tower(type: String) -> void:
	close()
	tower_chosen.emit(_tile, type)
