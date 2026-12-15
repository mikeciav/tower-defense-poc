extends "res://tests/support/headless_test.gd"
## Helpers for testing one tower against creeps placed by hand.


## A game with plenty of coins. Its wave has started, but no creep has entered, so tests can
## place creeps themselves with creep_at().
func started_game() -> Game:
	var config := GameConfig.new()
	config.starting_coins = 1000
	config.waves = normal_waves([1, 1])
	var game := Game.new(config)
	return game


func start(game: Game) -> void:
	game.start_wave()
	game.advance(Game.STEP)
	game.creeps.clear()


## A creep standing still with 1000 health, this far along the route.
func creep_at(game: Game, distance: float) -> Creep:
	var creep := Creep.new("normal", game.config.creep_types.normal)
	creep.hp = 1000
	creep.distance = distance
	creep.speed = 0.0
	game.creeps.append(creep)
	return creep


func damage_taken(creeps: Array) -> int:
	return creeps.reduce(func(total: int, creep: Creep) -> int: return total + 1000 - creep.hp, 0)


func record_attacks(game: Game) -> Array[Array]:
	var events: Array[Array] = []
	game.tower_attacked.connect(func(type: String, from: Vector2, to: Vector2, power: float) -> void:
		events.append([type, from, to, power]))
	return events


func expect_costs_more_than_basic(type: String) -> void:
	var types := GameConfig.new().tower_types
	for i in 3:
		expect(types[type].levels[i].cost >= 2 * types.basic.levels[i].cost,
			"%s level %d costs at least twice basic" % [type, i + 1])
