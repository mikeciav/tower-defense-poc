extends SceneTree

var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_expect_setting("application/config/name", "Tower Defense POC")
	_expect_setting("application/run/main_scene", "res://scenes/main.tscn")
	_expect_setting("application/config/icon", "res://icon.svg")
	_expect_setting("display/window/size/viewport_width", 1280)
	_expect_setting("display/window/size/viewport_height", 720)
	_expect_setting("display/window/stretch/mode", "canvas_items")
	_expect_setting("display/window/stretch/aspect", "expand")
	_expect_setting("display/window/handheld/orientation", 4)  # sensor landscape
	_expect_setting("rendering/renderer/rendering_method", "gl_compatibility")
	_expect_setting("rendering/renderer/rendering_method.mobile", "gl_compatibility")
	_expect_setting("rendering/textures/vram_compression/import_etc2_astc", true)
	_expect_setting("input_devices/pointing/emulate_mouse_from_touch", true)
	_finish()


func _expect_setting(name: String, expected: Variant) -> void:
	var actual: Variant = ProjectSettings.get_setting(name)
	if actual != expected:
		_failed = true
		print("FAIL: %s expected %s, got %s" % [name, expected, actual])


func _finish() -> void:
	if _failed:
		quit(1)
	else:
		print("PASS: test_project_settings")
		quit(0)
