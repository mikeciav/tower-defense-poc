class_name GameConfig
extends RefCounted
## Every number worth tweaking, in one place.

var lives: int = 5
var starting_coins: int = 50
var tower_cost: int = 10
var round_reward: int = 30        # coins for finishing a round

var waves: Array[int] = [5, 8, 12]  # creeps in each wave
var creep_interval: float = 0.8   # seconds between creeps
var creep_hp: int = 20
var creep_speed: float = 2.0      # tiles per second

var tower_damage: int = 10
var tower_range: float = 1.5      # tiles, center to center
var tower_cooldown: float = 1.0   # seconds between shots

# 9 x 12 fills the screen. For a bigger board, also shrink BoardView.TILE_SIZE.
var columns: int = 9
var rows: int = 12
