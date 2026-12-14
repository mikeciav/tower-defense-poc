class_name HomeScreen
extends Control

signal play_pressed


func _ready() -> void:
	%PlayButton.pressed.connect(play_pressed.emit)


func show_result(text: String) -> void:
	%Result.text = text
	%Result.show()
