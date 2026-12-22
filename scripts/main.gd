extends Control
## Switches between the home screen and a running game.

const GAME_SCREEN := preload("res://scenes/game_screen.tscn")
const TEST_MODE_COINS := 10000

var config := GameConfig.new()
var game_screen: GameScreen  # null while on the home screen

@onready var home: HomeScreen = $HomeScreen


func _ready() -> void:
	home.play_pressed.connect(_start_game)
	home.setup_pressed.connect(_start_game)


## Android's Back button or gesture. It's easy to trigger by accident near the edge of the
## board, so during a game it only closes the menu.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if game_screen:
		game_screen.close_menu()
	else:
		get_tree().quit()


func _start_game(setup: Dictionary = {}) -> void:
	home.hide()
	game_screen = GAME_SCREEN.instantiate()
	add_child(game_screen)
	var game := Game.new(config)
	if not setup.is_empty():
		game.apply_setup(setup)
	elif home.test_mode():  # only this game's coins change, never the settings
		game.coins = TEST_MODE_COINS
	game_screen.setup(game, home.test_mode() and setup.is_empty())
	game_screen.finished.connect(_on_game_finished)


func _on_game_finished(won: bool) -> void:
	game_screen.queue_free()
	game_screen = null
	home.show_result("You won!" if won else "You lost")
	home.show()
