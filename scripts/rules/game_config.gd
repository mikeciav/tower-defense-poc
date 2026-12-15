class_name GameConfig
extends RefCounted
## Every number worth tweaking, in one place.

var lives: int = 5
var starting_coins: int = 70
var round_reward: int = 30        # coins for finishing a round

# Health and speed (tiles per second). A new type also needs a picture in BoardView.CREEPS.
var creep_types: Dictionary[String, CreepType] = {
	"normal": CreepType.new(50, 2.0),
	"tough": CreepType.new(100, 1.4),
	"fast": CreepType.new(35, 5.0),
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
]
# Later waves get tougher, so that a long maze beats a few rows of towers. Each wave after
# growth_starts_after adds this share of a creep's base health: 0.4 means +40%, +80%, ...
var health_growth: float = 0.4
var growth_starts_after: int = 5
var creep_interval: float = 0.65   # seconds between creeps

# Building buys level 1; each later level is an upgrade. Cost, damage, seconds between shots.
# Upgrades add at least as much damage per coin as a new tower, so upgrading a tower in a good
# spot can beat building another one somewhere worse.
var tower_levels: Array[TowerLevel] = [
	TowerLevel.new(10, 10, 1.0),
	TowerLevel.new(15, 20, 0.8),
	TowerLevel.new(20, 33, 0.66),
]
var tower_range: float = 1.5      # tiles, center to center
var sell_refund: float = 0.5      # share of everything paid that selling gives back

# 9 x 12 fills the screen. For a bigger board, also shrink BoardView.TILE_SIZE.
var columns: int = 9
var rows: int = 12
