class_name GameConfig
extends RefCounted
## Every number worth tweaking, in one place.

var lives: int = 5
var starting_coins: int = 70
var round_reward: int = 30        # coins for finishing a round

# Health, speed (tiles per second), extra armor and bounty (coins per kill). A new type also
# needs a picture in BoardView.CREEPS.
var creep_types: Dictionary[String, CreepType] = {
	"normal": CreepType.new(50, 2.0, 0, 1),
	"tough": CreepType.new(100, 1.4, 2, 2),
	"fast": CreepType.new(35, 5.0, 0, 1),
}
# How many of each type enter in each wave. They're mixed together evenly.
var waves: Array[Dictionary] = [
	{"normal": 5},
	{"normal": 8},
	{"normal": 6, "fast": 4},
	{"normal": 6, "tough": 4},
	{"normal": 6, "fast": 5, "tough": 5},
	{"normal": 10, "fast": 6},
	{"normal": 8, "tough": 6},
	{"normal": 8, "fast": 15},
	{"normal": 6, "tough": 12},
	{"normal": 10, "fast": 10, "tough": 15},
	{"normal": 12, "fast": 8, "tough": 8},
	{"normal": 10, "fast": 15, "tough": 6},
	{"normal": 8, "fast": 6, "tough": 16},
	{"normal": 14, "fast": 14, "tough": 12},
	{"normal": 16, "fast": 16, "tough": 20},
]
# Later waves get tougher, so that a long maze beats a few rows of towers. Each wave after
# growth_starts_after adds this share of a creep's base health: 0.4 means +40%, +80%, ...
var health_growth: float = 0.4
var growth_starts_after: int = 5
var creep_interval: float = 0.65   # seconds between creeps
# Armor is taken off every hit, so many small hits fall off in later waves while big hits
# barely notice. After armor_starts_after, armor goes up by 1 every armor_every_waves waves,
# starting with the very next wave, on top of the creep type's extra armor. A hit always does at
# least min_damage.
var armor_starts_after: int = 5
var armor_every_waves: int = 2
var min_damage: int = 1

# Every kind of tower: name, range in tiles, and levels. Building buys level 1; each later level
# is an upgrade. A level is cost, damage, seconds between attacks. Each type also needs a class
# in Game.tower_classes and a picture and effect in BoardView.
# Upgrades add less damage per coin than a new tower, so they only pay off where the maze
# passes a tower several times. Stronger upgrades let maxed-out towers in a straight line win.
var tower_types: Dictionary[String, TowerType] = {
	"basic": TowerType.new("Tower", 1.5, [
		TowerLevel.new(10, 10, 1.0),
		TowerLevel.new(15, 15, 0.85),
		TowerLevel.new(20, 22, 0.72),
	] as Array[TowerLevel]),
	# Hits every creep within splash_radius tiles of where its bomb lands.
	# Its bombs take bomb_seconds to land, aimed where the target will be by then.
	"cannon": TowerType.new("Cannon", 2.0, [
		TowerLevel.new(20, 15, 1.6),
		TowerLevel.new(30, 22, 1.4),
		TowerLevel.new(40, 32, 1.2),
	] as Array[TowerLevel], {splash_radius = 2.0, bomb_seconds = 0.5}),
	# Fires a line from the tower through its target, line_length tiles long. Every creep within
	# half of line_width of it is hit.
	"railgun": TowerType.new("Railgun", 2.5, [
		TowerLevel.new(25, 20, 2.0),
		TowerLevel.new(35, 28, 1.8),
		TowerLevel.new(50, 40, 1.6),
	] as Array[TowerLevel], {line_length = 5.0, line_width = 1.0}),
	"sniper": TowerType.new("Sniper", 5.0, [
		TowerLevel.new(25, 45, 3.0),
		TowerLevel.new(35, 65, 2.7),
		TowerLevel.new(50, 90, 2.4),
	] as Array[TowerLevel]),
	# Hits every 0.5 s and stays on one creep. Each hit on the same creep adds the base damage once
	# more (1x, 2x, 3x...), up to max_power times the base.
	"laser": TowerType.new("Laser", 2.0, [
		TowerLevel.new(25, 4, 0.5),
		TowerLevel.new(35, 6, 0.5),
		TowerLevel.new(50, 8, 0.5),
	] as Array[TowerLevel], {max_power = 4}),
	# Lobs a fast ice ball that hits every creep within splash_radius where it lands, slowing each
	# one by slows[level - 1] (0.3 = 30% slower) for slow_seconds. Slows don't add up.
	"freeze": TowerType.new("Freeze", 2.0, [
		TowerLevel.new(25, 4, 1.6),
		TowerLevel.new(35, 6, 1.4),
		TowerLevel.new(50, 8, 1.2),
	] as Array[TowerLevel], {splash_radius = 2.0, bomb_seconds = 0.25, slows = [0.3, 0.4, 0.5], slow_seconds = 5.0, pierces_armor = true}),
	# Hits one creep for very little, but steals coins_per_hit coins with every hit. Upgrades only
	# make it attack faster.
	"bank_robber": TowerType.new("Bank Robber", 2.0, [
		TowerLevel.new(30, 3, 1.3),
		TowerLevel.new(40, 3, 0.95),
		TowerLevel.new(50, 3, 0.7),
	] as Array[TowerLevel], {coins_per_hit = 1, pierces_armor = true}),
	# Auras never attack (damage and cooldown are unused). Each buffs every other non-aura tower up
	# to aura_ranges[level - 1] tiles away in any direction, diagonals included (a square), by
	# aura_bonuses[level - 1]: more attacks per second for "speed", more damage for "damage".
	# Auras of the same kind don't add up: only the strongest one reaching a tower counts.
	"speed_aura": TowerType.new("Speed Aura", 0.0, [
		TowerLevel.new(25, 0, 0.0),
		TowerLevel.new(35, 0, 0.0),
		TowerLevel.new(50, 0, 0.0),
	] as Array[TowerLevel], {aura = "speed", aura_ranges = [2.0, 3.0, 4.0], aura_bonuses = [0.2, 0.35, 0.5]}),
	"damage_aura": TowerType.new("Damage Aura", 0.0, [
		TowerLevel.new(25, 0, 0.0),
		TowerLevel.new(35, 0, 0.0),
		TowerLevel.new(50, 0, 0.0),
	] as Array[TowerLevel], {aura = "damage", aura_ranges = [2.0, 3.0, 4.0], aura_bonuses = [0.2, 0.35, 0.5]}),
}
var sell_refund: float = 0.5      # share of everything paid that selling gives back

# 11 x 17 fills the screen. For a bigger board, also shrink BoardView.TILE_SIZE.
var columns: int = 11
var rows: int = 17
