extends Control
## Switches between the home screen and a running game.

const GAME_SCREEN := preload("res://scenes/game_screen.tscn")

var config := GameConfig.new()
var game_screen: GameScreen  # null while on the home screen

@onready var home: HomeScreen = $HomeScreen


func _ready() -> void:
	home.play_pressed.connect(_start_game)


func _start_game() -> void:
	home.hide()
	game_screen = GAME_SCREEN.instantiate()
	add_child(game_screen)
	game_screen.setup(Game.new(config))
	game_screen.finished.connect(_on_game_finished)


func _on_game_finished(won: bool) -> void:
	game_screen.queue_free()
	game_screen = null
	home.show_result("You won!" if won else "You lost")
	home.show()
