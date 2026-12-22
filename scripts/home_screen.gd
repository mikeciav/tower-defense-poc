class_name HomeScreen
extends Control

signal play_pressed
signal setup_pressed(setup: Dictionary)  # start from a saved state in Setups


func _ready() -> void:
	%PlayButton.pressed.connect(play_pressed.emit)
	%Wave4Setup.pressed.connect(func() -> void: setup_pressed.emit(Setups.wave_4()))
	var lit := StyleBoxFlat.new()  # how the test mode button looks when it's on
	lit.bg_color = Color("ffd166")
	lit.set_corner_radius_all(8)
	for state in ["pressed", "hover_pressed"]:
		%TestMode.add_theme_stylebox_override(state, lit)
		%TestMode.add_theme_color_override("font_%s_color" % state, Color.BLACK)
	%TestMode.toggled.connect(_on_test_mode_toggled)


func _on_test_mode_toggled(on: bool) -> void:
	%TestMode.text = "Test mode: 10,000 coins" if on else "Test mode: off"


## True if the player wants a test game: lots of coins, for trying towers out.
func test_mode() -> bool:
	return %TestMode.button_pressed


func show_result(text: String) -> void:
	%Result.text = text
	%Result.show()
