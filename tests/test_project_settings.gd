extends "res://tests/support/headless_test.gd"


func run_tests() -> void:
	_expect_setting("application/config/name", "Tower Defense POC")
	_expect_setting("application/run/main_scene", "res://scenes/main.tscn")
	_expect_setting("application/config/icon", "res://icon.svg")
	_expect_setting("application/config/quit_on_go_back", false)  # main.gd handles Back
	_expect_setting("display/window/size/viewport_width", 720)
	_expect_setting("display/window/size/viewport_height", 1280)
	_expect_setting("display/window/stretch/mode", "canvas_items")
	_expect_setting("display/window/stretch/aspect", "expand")
	_expect_setting("display/window/handheld/orientation", 5)  # sensor portrait
	_expect_setting("rendering/renderer/rendering_method", "gl_compatibility")
	_expect_setting("rendering/renderer/rendering_method.mobile", "gl_compatibility")
	_expect_setting("rendering/textures/vram_compression/import_etc2_astc", true)
	_expect_setting("input_devices/pointing/emulate_mouse_from_touch", true)


func _expect_setting(setting: String, expected: Variant) -> void:
	expect_eq(ProjectSettings.get_setting(setting), expected, setting)
