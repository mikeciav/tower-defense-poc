class_name Setups
extends RefCounted
## Saved game states to start from, for testing later waves without replaying the early ones.
## Each is {wave, lives, coins, towers}, where towers is a list of [tile, type, level].


## About to start wave 4 with a setup that reliably gets that far. Read from a screenshot of the
## owner's phone on 2026-12-21.
static func wave_4() -> Dictionary:
	var towers: Array = [[Vector2i(4, 0), "basic", 1]]
	for x in range(5, 10):
		towers.append([Vector2i(x, 1), "basic", 1])
	for x in range(4, 11):
		towers.append([Vector2i(x, 3), "basic", 1])
	return {wave = 4, lives = 5, coins = 30, towers = towers}
