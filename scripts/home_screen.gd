class_name HomeScreen
extends Control

signal play_pressed


func _ready() -> void:
	%PlayButton.pressed.connect(play_pressed.emit)


## True if the player wants a test game: lots of coins, for trying towers out.
func test_mode() -> bool:
	return %TestMode.button_pressed


func show_result(text: String) -> void:
	%Result.text = text
	%Result.show()
