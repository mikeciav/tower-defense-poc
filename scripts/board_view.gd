class_name BoardView
extends Control
## Draws the board, towers, creeps and shots, and reports taps on tiles and towers.

signal tile_tapped(tile: Vector2i)  # an empty tile that can be built on
signal tower_tapped(tile: Vector2i)

const TILE_SIZE := 64
const SHOT_SECONDS := 0.1

# On the board, each tower is a base that stays still and a turret, drawn pointing UP, that turns
# to face what it last attacked. TOWERS are the whole pictures, used for the build menu.
const BASES := {
	"basic": preload("res://assets/towers/base_basic.svg"),
	"cannon": preload("res://assets/towers/base_cannon.svg"),
	"railgun": preload("res://assets/towers/base_railgun.svg"),
	"sniper": preload("res://assets/towers/base_sniper.svg"),
	"laser": preload("res://assets/towers/base_laser.svg"),
	"speed_aura": preload("res://assets/towers/base_speed_aura.svg"),
	"damage_aura": preload("res://assets/towers/base_damage_aura.svg"),
	"freeze": preload("res://assets/towers/base_freeze.svg"),
	"bank_robber": preload("res://assets/towers/base_bank_robber.svg"),
}
const TURRETS := {
	"basic": preload("res://assets/towers/turret_basic.svg"),
	"cannon": preload("res://assets/towers/turret_cannon.svg"),
	"railgun": preload("res://assets/towers/turret_railgun.svg"),
	"sniper": preload("res://assets/towers/turret_sniper.svg"),
	"laser": preload("res://assets/towers/turret_laser.svg"),
	"speed_aura": preload("res://assets/towers/turret_speed_aura.svg"),
	"damage_aura": preload("res://assets/towers/turret_damage_aura.svg"),
	"freeze": preload("res://assets/towers/turret_freeze.svg"),
	"bank_robber": preload("res://assets/towers/turret_bank_robber.svg"),
}
const BADGE_COLORS := {"speed": Color("5ec8ff"), "damage": Color("ff6b6b")}
const UP := -PI / 2.0  # the angle turrets start at, and the direction their pictures point
const TURN_SPEED := 14.0  # radians per second
const BOMBS := {  # what each splash tower throws
	"cannon": preload("res://assets/towers/bomb.svg"),
	"freeze": preload("res://assets/towers/ice_ball.svg"),
}
const BLAST_COLORS := {"cannon": Color("ff8c42"), "freeze": Color("8fdcff")}
const SLOWED_TINT := Color("8fd0ff")
const COIN_COLOR := Color("ffd23f")
const BOMB_ARC := 1.2  # how high a half-second bomb flies at the top of its arc, in tiles; faster ones fly lower
const TOWERS := {  # one picture for each type in GameConfig.tower_types
	"basic": preload("res://assets/tower.svg"),
	"cannon": preload("res://assets/cannon.svg"),
	"railgun": preload("res://assets/railgun.svg"),
	"sniper": preload("res://assets/sniper.svg"),
	"laser": preload("res://assets/laser.svg"),
	"speed_aura": preload("res://assets/speed_aura.svg"),
	"damage_aura": preload("res://assets/damage_aura.svg"),
	"freeze": preload("res://assets/freeze.svg"),
	"bank_robber": preload("res://assets/bank_robber.svg"),
}
# The function that draws one attack, for each tower type. It gets the attack's dictionary from
# _on_tower_attacked and how far through its life it is (1.0 = just fired, 0.0 = gone).
const EFFECTS := {
	"basic": "_draw_bolt",
	"cannon": "_draw_launch",
	"railgun": "_draw_rail",
	"sniper": "_draw_tracer",
	"laser": "_draw_laser_hit",
	"speed_aura": "_draw_bolt",  # auras never attack; listed so every type has an entry
	"damage_aura": "_draw_bolt",
	"freeze": "_draw_launch",
	"bank_robber": "_draw_steal",
}
# The laser's beam itself is drawn every frame from laser_beams(); its effect is just a flash per hit.
const EFFECT_SECONDS := {"bank_robber": 0.5, "cannon": 0.12, "blast": 0.35, "railgun": 0.3, "sniper": 0.25, "laser": 0.15}  # how long an effect stays; SHOT_SECONDS otherwise
const CREEPS := {  # one picture for each type in GameConfig.creep_types
	"normal": preload("res://assets/creep_normal.svg"),
	"tough": preload("res://assets/creep_tough.svg"),
	"fast": preload("res://assets/creep_fast.svg"),
}

const OPEN_COLOR := Color("4f9d5d")
const GREYED_COLOR := Color("6f7a80")
const START_COLOR := Color("5aa9e6")
const EXIT_COLOR := Color("f4a259")
const SHOT_COLOR := Color("ffe08a")
const RAIL_COLOR := Color("6ee7ff")
const LASER_COLOR := Color("ff4d6d")
const HEALTH_COLOR := Color("7ef29a")
const LOW_HEALTH_COLOR := Color("ff5a5a")
const HEALTH_BAR := Vector2(48, 8)
const LEVEL_DOT_COLOR := Color("ffd166")

var _game: Game
var _shots: Array[Dictionary] = []  # type, from, to, power, seconds_left, duration
var _greyed: Array[Vector2i] = []   # open tiles that would wall off the route
var _facing := {}  # tower -> the angle its turret points now
var _aim := {}  # tower -> the angle its turret is turning toward


func setup(game: Game) -> void:
	_game = game
	custom_minimum_size = Vector2(game.config.columns, game.config.rows) * TILE_SIZE
	game.tower_attacked.connect(_on_tower_attacked)
	game.bomb_landed.connect(_on_bomb_landed)
	game.changed.connect(_refresh_greyed)
	_refresh_greyed()


func tile_center(tile: Vector2i) -> Vector2:
	return _to_pixels(tile)


func is_greyed(tile: Vector2i) -> bool:
	return _greyed.has(tile)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		var tile := Vector2i((click.position / TILE_SIZE).floor())
		if _game.phase != Game.Phase.BUILDING:
			return
		if _game.tower_at(tile):
			tower_tapped.emit(tile)
		elif _game.can_build(tile):
			tile_tapped.emit(tile)


## Which buffs the auras around a tower give it: "speed", "damage", both or neither.
func badges_for(tower) -> Array[String]:
	var badges: Array[String] = []
	if _game.is_aura(tower):
		return badges
	for kind in ["speed", "damage"]:
		if _game.aura_bonus(tower, kind) > 0.0:
			badges.append(kind)
	return badges


## Where a tower's turret points right now. Turrets start pointing UP.
func turret_angle(tower) -> float:
	return _facing.get(tower, UP)


## Where a bomb is drawn: along the straight line from cannon to landing spot, lifted into an
## arc that peaks halfway. In tile units.
func bomb_spot(bomb: Bomb) -> Vector2:
	var t := clampf(bomb.progress(), 0.0, 1.0)
	return bomb.from.lerp(bomb.to, t) + Vector2(0, -BOMB_ARC * (bomb.flight / 0.5) * sin(PI * t))


func _process(delta: float) -> void:
	for beam in laser_beams():  # a locked laser keeps tracking its creep
		_aim[_game.tower_at(Vector2i(beam.from))] = (beam.to - beam.from).angle()
	for tower in _game.towers:
		_facing[tower] = rotate_toward(turret_angle(tower), _aim.get(tower, UP), TURN_SPEED * delta)
	for shot in _shots:
		shot.seconds_left -= delta
	_shots = _shots.filter(func(shot: Dictionary) -> bool: return shot.seconds_left > 0.0)
	queue_redraw()


func _draw() -> void:
	if _game == null:
		return
	for y in _game.config.rows:
		for x in _game.config.columns:
			_draw_tile(Vector2i(x, y))
	for tower in _game.towers:
		_draw_sprite(BASES.get(tower.type, BASES.basic), tower.tile)  # basic if a type has none
		_draw_turret(tower)
		_draw_level(tower)
		_draw_badges(tower)
	for creep in _game.creeps:
		var at := _game.board.position_at(creep.distance)
		_draw_sprite(CREEPS[creep.type], at)
		if creep.slow > 0.0:  # an icy ring, rather than a tint that would hide the creep's own color
			draw_arc(_to_pixels(at), TILE_SIZE * 0.36, 0.0, TAU, 32, Color(SLOWED_TINT, 0.9), 4.0, true)
			draw_circle(_to_pixels(at), TILE_SIZE * 0.36, Color(SLOWED_TINT, 0.18))
	for creep in _game.creeps:  # after all creeps, so none of them covers a bar
		if creep.health_left() < 1.0:
			_draw_health_bar(creep)
	for beam in laser_beams():
		_draw_beam(beam)
	for bomb in _game.bombs:
		_draw_bomb(bomb)
	for shot in _shots:
		var effect: String = "_draw_blast" if shot.type == "blast" else EFFECTS.get(shot.type, EFFECTS.basic)
		call(effect, shot, shot.seconds_left / shot.duration)


func _refresh_greyed() -> void:
	_greyed.clear()
	if _game.phase != Game.Phase.BUILDING:
		return
	# Only a tile on the route can block it.
	for tile in _game.board.route:
		if _game.board.is_open(tile) and not _game.board.can_build(tile):
			_greyed.append(tile)


func _draw_tile(tile: Vector2i) -> void:
	var rect := Rect2(Vector2(tile) * TILE_SIZE, Vector2.ONE * TILE_SIZE)
	draw_rect(rect.grow(-1.5), _tile_color(tile))  # the gap shows as a grid line


func _tile_color(tile: Vector2i) -> Color:
	if tile == _game.board.start:
		return START_COLOR
	if tile == _game.board.exit:
		return EXIT_COLOR
	if is_greyed(tile):
		return GREYED_COLOR
	return OPEN_COLOR


func _draw_sprite(texture: Texture2D, at: Vector2, tint: Color = Color.WHITE) -> void:
	var size_px := Vector2.ONE * TILE_SIZE
	draw_texture_rect(texture, Rect2(_to_pixels(at) - size_px / 2.0, size_px), false, tint)


## One dot per level, along the bottom of the tower.
func _draw_level(tower) -> void:
	var bottom := _to_pixels(tower.tile) + Vector2(0, TILE_SIZE * 0.36)
	for i in tower.level:
		var dot := bottom + Vector2((i - (tower.level - 1) / 2.0) * 18.0, 0)
		draw_circle(dot, 7.5, Color.BLACK)
		draw_circle(dot, 5.5, LEVEL_DOT_COLOR)


func _draw_health_bar(creep: Creep) -> void:
	var center := _to_pixels(_game.board.position_at(creep.distance))
	var bar := Rect2(center - Vector2(HEALTH_BAR.x / 2.0, TILE_SIZE / 2.0 + HEALTH_BAR.y), HEALTH_BAR)
	draw_rect(bar.grow(2.0), Color.BLACK)
	bar.size.x *= creep.health_left()
	draw_rect(bar, LOW_HEALTH_COLOR.lerp(HEALTH_COLOR, creep.health_left()))


## Center of a position in tile units, in this control's pixels.
func _to_pixels(at: Vector2) -> Vector2:
	return (at + Vector2(0.5, 0.5)) * TILE_SIZE


## The basic tower's attack: a thin line that fades out.
func _draw_bolt(shot: Dictionary, life: float) -> void:
	draw_line(_to_pixels(shot.from), _to_pixels(shot.to), Color(SHOT_COLOR, life), 6.0, true)


## Small dots in the tower's top corners: blue for a speed buff, red for a damage buff.
func _draw_badges(tower) -> void:
	var corner := _to_pixels(tower.tile) - Vector2.ONE * TILE_SIZE * 0.32
	for badge in badges_for(tower):
		var color: Color = BADGE_COLORS[badge]
		draw_circle(corner, 7.0, Color.BLACK)
		draw_circle(corner, 5.0, color)
		corner.x += TILE_SIZE * 0.64


func _draw_turret(tower) -> void:
	var size_px := Vector2.ONE * TILE_SIZE
	draw_set_transform(_to_pixels(tower.tile), turret_angle(tower) - UP)
	draw_texture_rect(TURRETS.get(tower.type, TURRETS.basic), Rect2(-size_px / 2.0, size_px), false)
	draw_set_transform(Vector2.ZERO)


## A bomb in the air, with its shadow on the ground below.
func _draw_bomb(bomb: Bomb) -> void:
	var ground := _to_pixels(bomb.from.lerp(bomb.to, clampf(bomb.progress(), 0.0, 1.0)))
	draw_circle(ground, TILE_SIZE * 0.18, Color(0, 0, 0, 0.3))
	var size_px := Vector2.ONE * TILE_SIZE * 0.5
	draw_texture_rect(BOMBS.get(bomb.type, BOMBS.cannon), Rect2(_to_pixels(bomb_spot(bomb)) - size_px / 2.0, size_px), false)


## The cannon firing: a puff at the cannon. The bomb itself is drawn from Game.bombs.
func _draw_launch(shot: Dictionary, life: float) -> void:
	draw_circle(_to_pixels(shot.from), TILE_SIZE * 0.3 * (1.5 - life), Color(Color.WHITE, life * 0.5))


## A bomb landing: a ring the size of the blast that grows and fades.
func _draw_blast(shot: Dictionary, life: float) -> void:
	var center := _to_pixels(shot.to)
	var color: Color = BLAST_COLORS.get(shot.get("bomb_type", "cannon"), BLAST_COLORS.cannon)
	var radius: float = _game.config.tower_types[shot.get("bomb_type", "cannon")].options.splash_radius * TILE_SIZE
	draw_circle(center, radius * (1.0 - life * 0.5), Color(color, life * 0.25))
	draw_arc(center, radius * (1.0 - life * 0.5), 0.0, TAU, 48, Color(color, life), 4.0, true)


## The railgun's attack: a wide bright line the full length of the shot.
func _draw_rail(shot: Dictionary, life: float) -> void:
	draw_line(_to_pixels(shot.from), _to_pixels(shot.to), Color(RAIL_COLOR, life * 0.35), 18.0, true)
	draw_line(_to_pixels(shot.from), _to_pixels(shot.to), Color(Color.WHITE, life), 5.0, true)


## The sniper's attack: a thin tracer and a flash on the creep it hit.
func _draw_tracer(shot: Dictionary, life: float) -> void:
	draw_line(_to_pixels(shot.from), _to_pixels(shot.to), Color(Color.WHITE, life), 2.0, true)
	draw_circle(_to_pixels(shot.to), 14.0 * life, Color(Color.WHITE, life))


## Every laser's beam right now: from the tower to wherever its creep is this frame, so the beam
## follows a walking creep smoothly. Each is {from, to, power}, in tile units.
func laser_beams() -> Array[Dictionary]:
	var beams: Array[Dictionary] = []
	if _game.phase != Game.Phase.WAVE:
		return beams
	for tower in _game.towers:
		if tower.attack is BeamAttack and tower.attack.target and _game.creeps.has(tower.attack.target):
			beams.append({from = Vector2(tower.tile), to = _game.creep_position(tower.attack.target),
				power = tower.attack.power})
	return beams


## A laser beam: thicker as it ramps up.
func _draw_beam(beam: Dictionary) -> void:
	var width: float = 2.0 + 2.5 * beam.power
	draw_line(_to_pixels(beam.from), _to_pixels(beam.to), Color(LASER_COLOR, 0.45), width + 6.0, true)
	draw_line(_to_pixels(beam.from), _to_pixels(beam.to), Color(Color.WHITE, 0.9), width * 0.4, true)


## Each laser hit: a quick flash on the creep.
func _draw_laser_hit(shot: Dictionary, life: float) -> void:
	draw_circle(_to_pixels(shot.to), 10.0 + 4.0 * shot.power * life, Color(LASER_COLOR, life * 0.6))


## The Bank Robber's hit: a thin line, then a coin floating up off the creep.
func _draw_steal(shot: Dictionary, life: float) -> void:
	draw_line(_to_pixels(shot.from), _to_pixels(shot.to), Color(COIN_COLOR, life), 3.0, true)
	var coin := _to_pixels(shot.to) - Vector2(0, TILE_SIZE * 0.6 * (1.0 - life))
	draw_circle(coin, 9.0, Color(Color("8a6d12"), life))
	draw_circle(coin, 7.0, Color(COIN_COLOR, life))


func _on_bomb_landed(at: Vector2, type: String) -> void:
	_shots.append({type = "blast", bomb_type = type, from = at, to = at, power = 1.0, seconds_left = EFFECT_SECONDS.blast,
		duration = EFFECT_SECONDS.blast})


func _on_tower_attacked(type: String, from: Vector2, to: Vector2, power: float) -> void:
	_aim[_game.tower_at(Vector2i(from))] = (to - from).angle()
	var duration: float = EFFECT_SECONDS.get(type, SHOT_SECONDS)
	_shots.append({type = type, from = from, to = to, power = power, seconds_left = duration, duration = duration})
