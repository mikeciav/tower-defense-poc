extends Control
## Switches between the home screen and a running game.

const GAME_SCREEN := preload("res://scenes/game_screen.tscn")

var config := GameConfig.new()
var game_screen: GameScreen  # null while on the home screen

@onready var home: HomeScreen = $HomeScreen


func _ready() -> void:
	home.play_pressed.connect(_start_game)


## Android's Back button or gesture. It's easy to trigger by accident near the edge of the
## board, so during a game it only closes the menu.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if game_screen:
		game_screen.close_menu()
	else:
		get_tree().quit()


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
