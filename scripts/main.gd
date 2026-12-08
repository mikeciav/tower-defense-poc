extends Control

var tap_count: int = 0

@onready var _tap_label: Label = $VBox/TapCount


func _unhandled_input(event: InputEvent) -> void:
	# Phone touches arrive as emulated left clicks (emulate_mouse_from_touch),
	# so handling only mouse buttons counts each tap once on phone and desktop.
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		register_tap()


func register_tap() -> void:
	tap_count += 1
	_tap_label.text = "Taps: %d" % tap_count
