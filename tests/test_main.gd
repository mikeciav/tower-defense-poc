extends SceneTree

var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var title: Label = main.get_node("VBox/Title")
	var counter: Label = main.get_node("VBox/TapCount")

	_expect(title.text == "Tower Defense POC", "title text, got '%s'" % title.text)
	_expect(counter.text == "Taps: 0", "starts at zero, got '%s'" % counter.text)

	main._unhandled_input(_click(true))
	_expect(counter.text == "Taps: 1", "press counts once, got '%s'" % counter.text)

	main._unhandled_input(_click(false))
	_expect(counter.text == "Taps: 1", "release does not count, got '%s'" % counter.text)

	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	main._unhandled_input(touch)
	_expect(counter.text == "Taps: 1", "raw touch ignored (arrives as emulated click), got '%s'" % counter.text)

	main._unhandled_input(_click(true, MOUSE_BUTTON_RIGHT))
	_expect(counter.text == "Taps: 1", "right click ignored, got '%s'" % counter.text)

	main._unhandled_input(_click(true))
	_expect(counter.text == "Taps: 2", "second press counts, got '%s'" % counter.text)

	for node in [main, main.get_node("VBox"), title, counter]:
		_expect((node as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"%s must ignore mouse so taps reach _unhandled_input" % node.name)

	_finish()


func _click(pressed: bool, button: MouseButton = MOUSE_BUTTON_LEFT) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	return event


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failed = true
		print("FAIL: " + message)


func _finish() -> void:
	if _failed:
		quit(1)
	else:
		print("PASS: test_main")
		quit(0)
