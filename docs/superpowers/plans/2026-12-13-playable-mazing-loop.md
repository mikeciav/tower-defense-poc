# Playable Mazing Loop Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A playable tower defense loop: build a maze of towers with coins, survive 3 waves of creeps, win or lose, and play again.

**Architecture:** Plain `RefCounted` classes in `scripts/rules/` own every rule and know nothing about nodes, input or real time. Scenes in `scenes/` draw that state, pass taps along, and feed elapsed seconds to `Game.advance()`. The rules notify scenes through signals.

**Tech Stack:** Godot 4.7.2, GDScript, `AStarGrid2D`, the existing `make check` / `make android`.

**Spec:** `docs/superpowers/specs/2026-12-13-playable-mazing-loop-design.md`

## Global Constraints

- Files in `scripts/rules/` never reference nodes, scenes, input, or the clock.
- Starting numbers live only in `GameConfig`: lives 5, coins 50, tower cost 10, round reward 30, waves `[5, 8, 12]`, creep interval 0.8 s, creep HP 1, creep speed 2 tiles/s, tower damage 1, tower range 1.5 tiles, tower cooldown 1 s.
- Board: 9 columns × 12 rows, start `(4, 0)`, exit `(4, 11)`, no diagonal movement.
- The simulation runs in fixed 1/60 s steps. Order within a step: creeps enter, creeps move, leaks, towers fire, round-over check.
- Base resolution 720×1280, stretch `canvas_items` / `expand`, orientation 5 (sensor portrait).
- Input: handle left clicks only (touch arrives as emulated clicks).
- All art is original SVG. No third-party assets.
- Typed GDScript, tabs, matching the existing scripts. Commit the `.uid` and `.import` files Godot generates.
- Phone installs only through `make android` (Android user 0). Never use plain `adb install`.
- Work on branch `playable-loop`. No Claude attribution in commits or PRs. Never merge PRs.

## Review Focus

1. **One tap does two things,** such as closing the menu and also opening a new one or pressing Start. Expected: a tap outside the menu only closes it. Pinned in Task 5 with real input events.
2. **The app returns from the background or hits a slow frame,** so one frame reports many seconds. Expected: the wave doesn't jump ahead. Pinned in Task 4 (frame time capped at 0.25 s).
3. **Double-tapping Start or Buy.** Expected: one wave starts; one tower is built and paid for. Pinned in Tasks 2 and 5.
4. **Building on a square at the board's edge or corner.** Expected: the whole menu is on screen and tappable. Pinned in Task 5.
5. **Playing a second game after the first ends.** Expected: nothing carries over, and the old game can't end the new one. Pinned in Task 4.

## Board Tracking

Before Task 1, create one story per task as sub-issues of #20, with acceptance criteria taken from the task. Move each to **In progress** when it starts and **In review** once its code is pushed; merging the PR closes them. Commits use `Refs #N`. The criterion "Wiki updated with any new concepts" sits on the feature story #20 and is met by Task 7, because wiki code links must point at commits already on `main`.

## File Structure

| File | Responsibility |
|---|---|
| `scripts/rules/game_config.gd` | All tweakable numbers |
| `scripts/rules/board.gd` | Tiles, towers' tiles, route, what can be built on |
| `scripts/rules/creep.gd`, `tower.gd` | Small state holders |
| `scripts/rules/game.gd` | Coins, lives, waves, combat, win/lose |
| `scenes/main.tscn` + `scripts/main.gd` | Switches between home and game |
| `scenes/home_screen.tscn` + `scripts/home_screen.gd` | Title, result message, Play |
| `scenes/game_screen.tscn` + `scripts/game_screen.gd` | HUD, start button, drives the game clock |
| `scripts/board_view.gd` | Draws the board, reports tapped tiles |
| `scripts/tower_menu.gd` | The pop-up menu |
| `assets/tower.svg`, `assets/creep.svg` | Art |
| `tests/support/headless_test.gd` | Shared test base |

---

### Task 1: Board and route

**Files:**
- Create: `scripts/rules/game_config.gd`, `scripts/rules/board.gd`, `tests/support/headless_test.gd`
- Modify: `tests/test_project_settings.gd` (use the shared base)
- Test: `tests/test_board.gd`

**Interfaces:**
- Produces:
  - `class_name GameConfig extends RefCounted` with vars `lives: int`, `starting_coins: int`, `tower_cost: int`, `round_reward: int`, `waves: Array[int]`, `creep_interval: float`, `creep_hp: int`, `creep_speed: float`, `tower_damage: int`, `tower_range: float`, `tower_cooldown: float`, `columns: int`, `rows: int`.
  - `class_name Board extends RefCounted`: `_init(columns: int, rows: int)`, `var start: Vector2i`, `var exit: Vector2i`, `var route: Array[Vector2i]`, `is_inside(tile: Vector2i) -> bool`, `has_tower(tile: Vector2i) -> bool`, `is_open(tile: Vector2i) -> bool` (inside, no tower, not start or exit), `can_build(tile: Vector2i) -> bool` (open and leaves a route), `add_tower(tile: Vector2i) -> bool`, `route_length() -> float` (tiles walked, `route.size() - 1`), `position_at(distance: float) -> Vector2` (tile units; tile centers are whole numbers).
  - Test base: `extends SceneTree`; subclasses override `func run_tests() -> void` (may `await`) and call `expect(condition: bool, message: String)` and `expect_eq(actual: Variant, expected: Variant, message: String)`. It prints `FAIL:` / `PASS:` lines and quits 1 / 0 like the current tests.

- [ ] **Step 1: Extract the test base** into `tests/support/headless_test.gd` from the code the two existing tests share, and move `test_project_settings.gd` onto it. The file must not be named `test_*`, or `make check` would run it.
  Run: `make check`. Expected: both existing tests still pass.

- [ ] **Step 2: Write the failing board tests** in `tests/test_board.gd`:

```gdscript
extends "res://tests/support/headless_test.gd"


func run_tests() -> void:
	_test_straight_route()
	_test_route_goes_around_tower()
	_test_last_gap_cannot_be_filled()
	_test_diagonal_gap_is_not_a_gap()
	_test_unbuildable_tiles()
	_test_position_along_route()


func _test_straight_route() -> void:
	var board := Board.new(9, 12)
	expect_eq(board.start, Vector2i(4, 0), "start")
	expect_eq(board.exit, Vector2i(4, 11), "exit")
	expect_eq(board.route_length(), 11.0, "straight route")


func _test_route_goes_around_tower() -> void:
	var board := Board.new(9, 12)
	expect(board.add_tower(Vector2i(4, 5)), "tower on the route is allowed")
	expect_eq(board.route_length(), 13.0, "detour adds two tiles")
	expect(not board.route.has(Vector2i(4, 5)), "route avoids the tower")
	for i in range(1, board.route.size()):
		var step := (board.route[i] - board.route[i - 1]).abs()
		expect_eq(step.x + step.y, 1, "no diagonal steps")


func _test_last_gap_cannot_be_filled() -> void:
	var board := Board.new(9, 12)
	for x in 8:
		expect(board.add_tower(Vector2i(x, 5)), "wall tile %d" % x)
	var route := board.route.duplicate()
	expect(not board.can_build(Vector2i(8, 5)), "last gap is blocked")
	expect(not board.add_tower(Vector2i(8, 5)), "last gap is refused")
	expect_eq(board.route, route, "refusal leaves the route alone")
	expect(board.can_build(Vector2i(0, 7)), "other tiles stay open")


func _test_diagonal_gap_is_not_a_gap() -> void:
	var board := Board.new(9, 12)
	for tile in [Vector2i(0, 5), Vector2i(1, 5), Vector2i(2, 5), Vector2i(3, 5),
			Vector2i(5, 6), Vector2i(6, 6), Vector2i(7, 6), Vector2i(8, 6)]:
		board.add_tower(tile)
	expect(not board.can_build(Vector2i(4, 6)), "a corner-to-corner gap doesn't count")


func _test_unbuildable_tiles() -> void:
	var board := Board.new(9, 12)
	board.add_tower(Vector2i(2, 2))
	for tile in [board.start, board.exit, Vector2i(2, 2), Vector2i(-1, 0), Vector2i(9, 3), Vector2i(0, 12)]:
		expect(not board.can_build(tile), "can't build on %s" % tile)


func _test_position_along_route() -> void:
	var board := Board.new(9, 12)
	expect_eq(board.position_at(0.0), Vector2(4, 0), "begins at the start")
	expect_eq(board.position_at(2.5), Vector2(4, 2.5), "between tiles")
	expect_eq(board.position_at(99.0), Vector2(4, 11), "stops at the exit")
```

- [ ] **Step 3: Run to see it fail.** Run: `make check`. Expected: fails because `Board` isn't declared.

- [ ] **Step 4: Implement `GameConfig` and `Board`.** `Board` wraps an `AStarGrid2D` with `DIAGONAL_MODE_NEVER`. A tile that isn't on the current route can't block it, so `can_build` only needs a trial search for tiles on the route: mark it solid, search, unmark it.

- [ ] **Step 5: Run to see it pass.** Run: `make check`. Expected: `PASS` for every test, exit 0.

- [ ] **Step 6: Commit** as "Add board rules with mazing route".

---

### Task 2: Coins, waves, lives, win and lose

**Files:**
- Create: `scripts/rules/creep.gd`, `scripts/rules/tower.gd`, `scripts/rules/game.gd`
- Test: `tests/test_game.gd`

**Interfaces:**
- Consumes: `GameConfig`, `Board`.
- Produces:
  - `class_name Creep extends RefCounted`: `hp: int`, `distance: float`.
  - `class_name Tower extends RefCounted`: `tile: Vector2i`, `cooldown_left: float`.
  - `class_name Game extends RefCounted`:
    - `enum Phase { BUILDING, WAVE, WON, LOST }`
    - `signal changed` (coins, lives, wave, phase or towers changed), `signal finished(won: bool)` (emitted once), `signal tower_fired(from: Vector2, to: Vector2)` (tile units; used in Task 3)
    - `config`, `board`, `phase: Phase`, `wave: int` (from 1), `lives: int`, `coins: int`, `towers: Array[Tower]`, `creeps: Array[Creep]`
    - `_init(config: GameConfig = GameConfig.new())`, `can_afford_tower() -> bool`, `can_build(tile: Vector2i) -> bool` (building phase and `board.can_build`; ignores coins), `build_tower(tile: Vector2i) -> bool`, `start_wave() -> bool`, `advance(seconds: float) -> void`

- [ ] **Step 1: Write the failing tests** in `tests/test_game.gd`, using the base from Task 1. A helper `_config(waves: Array[int]) -> GameConfig` overrides the waves. Tests and assertions:

| Test | Setup | Assert |
|---|---|---|
| `_test_defaults` | `Game.new()` | lives 5, coins 50, wave 1, phase `BUILDING`, `config.waves == [5, 8, 12]` |
| `_test_building_spends_coins` | `starting_coins = 10` | first `build_tower(Vector2i(0, 3))` is true and coins 0; second, at `(1, 3)`, is false, coins 0, 1 tower |
| `_test_refused_tile_costs_nothing` | build on `board.start` | false, coins 50 |
| `_test_same_tile_twice` | build `(0, 3)` twice | second is false, coins 40 |
| `_test_no_building_during_wave` | start the wave | `can_build` and `build_tower` are false; second `start_wave()` is false |
| `_test_leak_timing` | waves `[1, 1, 1]`, start | after `advance(5.4)` lives 5; after another `advance(0.2)` lives 4 |
| `_test_round_pays_and_moves_on` | waves `[2, 1, 1]`, start, `advance(20.0)` | phase `BUILDING`, wave 2, lives 3, coins 80, no creeps |
| `_test_round_waits_for_all_creeps` | waves `[2, 1, 1]`, `creep_interval = 10.0`, start, `advance(7.0)` | phase still `WAVE` with lives 4 |
| `_test_doing_nothing_loses` | defaults, start, `advance(60.0)` | phase `LOST`, lives 0, coins 50, `finished` emitted once with `false`, further `advance` and `start_wave` change nothing |
| `_test_surviving_wins` | waves `[1, 1, 1]`, play all three | phase `WON`, lives 2, coins 110, wave 3, `finished` emitted once with `true` |
| `_test_last_leak_on_last_life_loses` | waves `[1, 1, 1]`, `lives = 3`, play all three | phase `LOST` |
| `_test_frame_rate_does_not_matter` | defaults with 3 towers built, start | one `advance(30.0)` and 3600 × `advance(1.0 / 120.0)` give equal lives, coins, wave and phase |
| `_test_time_stands_still_while_building` | `advance(100.0)` before any wave | no creeps, lives 5; then starting a wave and `advance(0.1)` gives exactly 1 creep |

- [ ] **Step 2: Run to see it fail.** Run: `make check`. Expected: fails because `Game` isn't declared.

- [ ] **Step 3: Implement the three classes.** `advance` collects time and runs whole 1/60 s steps only while the phase is `WAVE`; leftover time is dropped when a wave ends. The first creep enters on the wave's first step. The tower-firing part of the step comes in Task 3.

- [ ] **Step 4: Run to see it pass.** Run: `make check`. Expected: all `PASS`, exit 0.

- [ ] **Step 5: Commit** as "Add game rules for coins, waves and lives".

---

### Task 3: Tower combat

**Files:**
- Modify: `scripts/rules/game.gd`
- Test: `tests/test_combat.gd`

**Interfaces:**
- Consumes: `Game`, `Tower`, `Creep` from Task 2.
- Produces: `tower_fired(from, to)` emitted once per shot.

- [ ] **Step 1: Write the failing tests** in `tests/test_combat.gd`. Unless noted: waves `[1, 1, 1]`, play wave 1 to the end, and count `tower_fired`. A creep on the straight route stays in range of a tower at `(5, 3)` for about 1.12 s.

| Test | Setup | Assert |
|---|---|---|
| `_test_kills_creep_in_range` | tower `(5, 3)` | lives 5, 1 shot |
| `_test_out_of_range_never_fires` | tower `(6, 3)` | lives 4, 0 shots |
| `_test_cooldown_limits_shots` | tower `(5, 3)`, `creep_hp = 3` | lives 4, 2 shots |
| `_test_damage_adds_up` | tower `(5, 3)`, `creep_hp = 2` | lives 5, 2 shots |
| `_test_targets_creep_closest_to_exit` | tower `(5, 3)`, waves `[2, 1, 1]`, `creep_interval = 0.3`, `creep_hp = 2` | lives 4 (both shots hit the first creep) |
| `_test_no_shot_wasted_on_dead_creep` | towers `(5, 3)` and `(3, 3)`, waves `[2, 1, 1]`, `creep_interval = 0.1` | lives 5, 2 shots |
| `_test_tower_ready_for_next_wave` | tower `(5, 3)`, play two waves | lives 5, 2 shots |
| `_test_default_game_can_be_won` | defaults; towers `(5, 1) (5, 3) (5, 5) (5, 7) (5, 9)`, then `(3, 1) (3, 3) (3, 5)`, then `(3, 7) (3, 9) (5, 10)` before waves 1, 2, 3 | every build succeeds, phase `WON` |

- [ ] **Step 2: Run to see it fail.** Run: `make check`. Expected: `FAIL` lines for every test except `_test_out_of_range_never_fires`.

- [ ] **Step 3: Implement firing** in the step, after leaks and before the round-over check. Towers fire in build order and start each wave ready. The cooldown always runs down. A creep at 0 HP is removed immediately, so the next tower can't target it.

- [ ] **Step 4: Run to see it pass.** Run: `make check`. Expected: all `PASS`, exit 0.

- [ ] **Step 5: Commit** as "Add tower combat".

---

### Task 4: Portrait screens and a running wave

**Files:**
- Create: `scenes/home_screen.tscn`, `scenes/game_screen.tscn`, `scripts/home_screen.gd`, `scripts/game_screen.gd`, `scripts/board_view.gd`, `assets/tower.svg`, `assets/creep.svg`
- Modify: `project.godot`, `scenes/main.tscn`, `scripts/main.gd`, `tests/test_project_settings.gd`
- Delete: `tests/test_main.gd` and its `.uid` (the tap counter is gone)
- Test: `tests/test_screens.gd`

**Interfaces:**
- Consumes: `Game` (Tasks 2-3).
- Produces:
  - `main.gd`: `var config: GameConfig` (set before starting a game to change the rules in tests), `home: HomeScreen`, `game_screen: GameScreen` (null while on the home screen).
  - `class_name HomeScreen extends Control`: `signal play_pressed`, `show_result(text: String)`; nodes `%Title`, `%Result`, `%PlayButton`.
  - `class_name GameScreen extends Control`: `setup(game: Game) -> void`, `var game: Game`, `signal finished(won: bool)`, `const MAX_FRAME_SECONDS := 0.25`, `static func top_inset(safe_area: Rect2i, window_size: Vector2i, viewport_height: float) -> float`; nodes `%WaveLabel`, `%LivesLabel`, `%CoinsLabel`, `%BoardView`, `%StartButton`.
  - `class_name BoardView extends Control`: `const TILE_SIZE := 76`, `setup(game: Game) -> void`, `tile_center(tile: Vector2i) -> Vector2` (local coordinates), `signal tile_tapped(tile: Vector2i)` (emitted from Task 5).

- [ ] **Step 1: Update the settings test** to expect 720×1280 and orientation 5.
  Run: `make check`. Expected: three `FAIL` lines. Then change `project.godot` and see it pass.

- [ ] **Step 2: Write the failing screen tests** in `tests/test_screens.gd`. Load `main.tscn`, add it to `root`, and await two `process_frame`s so the layout settles. Press buttons by emitting `pressed`.

| Test | Assert |
|---|---|
| `_test_opens_on_home` | title `Tower Defense`, Play visible, result label hidden, no game screen |
| `_test_play_shows_hud` | after Play: `Wave 1/3`, lives 5 and coins 50 shown, start button reads `Start wave 1` |
| `_test_start_button_hides_during_wave` | hidden after pressing it; visible again and reading `Start wave 2` after a survived round (`waves = [1, 1, 1]`) |
| `_test_loss_returns_home` | after losing: home visible, result reads `You lost`, game screen gone |
| `_test_win_returns_home` | `waves = [1, 1, 1]`, play all three: result reads `You won!` |
| `_test_second_game_is_fresh` | build a tower, lose, press Play: wave 1, 5 lives, 50 coins, no towers; advancing the first `Game` object further doesn't change the screen |
| `_test_long_frame_is_capped` | start a wave, call `game_screen._process(60.0)`: lives 5, phase still `WAVE` |
| `_test_top_inset` | `top_inset(Rect2i(0, 120, 1080, 2280), Vector2i(1080, 2400), 1600.0)` is 80.0; an empty `Rect2i()` gives 0.0 |

- [ ] **Step 3: Run to see it fail.** Run: `make check`. Expected: `FAIL` or script errors naming the missing screens.

- [ ] **Step 4: Build the screens.** `GameScreen._process(delta)` calls `game.advance(minf(delta, MAX_FRAME_SECONDS))`. `BoardView` redraws every frame: tiles, start, exit, towers, creeps, and a line for each `tower_fired` that fades within 0.1 s. Center the board between the HUD and the start button, and apply `top_inset` to the HUD.

- [ ] **Step 5: Run to see it pass.** Run: `make check`. Expected: all `PASS`, exit 0.

- [ ] **Step 6: Look at it.** Run the game in a window, save a screenshot of the home screen and of a running wave, and check that nothing overlaps or is cut off at 720×1280 and 720×1600.

- [ ] **Step 7: Commit** as "Add portrait home and game screens".

---

### Task 5: Tap to build

**Files:**
- Create: `scripts/tower_menu.gd`
- Modify: `scenes/game_screen.tscn`, `scripts/game_screen.gd`, `scripts/board_view.gd`
- Test: `tests/test_building.gd`

**Interfaces:**
- Consumes: `BoardView.tile_tapped`, `BoardView.tile_center`, `Game.can_build`, `Game.can_afford_tower`, `Game.build_tower`.
- Produces: `class_name TowerMenu extends Control` (full-screen, invisible until opened, `MOUSE_FILTER_STOP` so it catches outside taps): `open(tile: Vector2i, anchor: Vector2, cost: int, affordable: bool) -> void`, `close() -> void`, `signal tower_chosen(tile: Vector2i)`; nodes `%Panel`, `%TowerButton`. In the game screen it is `%TowerMenu`.

- [ ] **Step 1: Write the failing tests** in `tests/test_building.gd`. Taps go through the viewport with `root.push_input()` (a left press and release at a global position), so mouse filters and overlap are really exercised.

| Test | Assert |
|---|---|
| `_test_tap_opens_menu` | tapping `(0, 3)` shows the menu; the button text includes the cost, `10` |
| `_test_buying_builds_tower` | tap the tile, tap the button: tower at `(0, 3)`, coins 40, menu closed |
| `_test_double_tap_buys_once` | tap the button's position twice: 1 tower, coins 40 |
| `_test_outside_tap_only_closes` | menu open, tap another open tile: menu closed, not reopened; menu open, tap the start button: menu closed, phase still `BUILDING` |
| `_test_unaffordable_is_disabled` | `starting_coins = 0`: the menu opens, the button is disabled, tapping it builds nothing |
| `_test_blocked_tile_is_grey_and_dead` | wall off row 5 except `(8, 5)` with `starting_coins = 100`: `board_view.is_greyed(Vector2i(8, 5))` is true, tapping it opens nothing, `(0, 7)` isn't grey |
| `_test_no_building_during_wave` | start a wave: no tile is grey, tapping `(0, 3)` opens nothing |
| `_test_menu_stays_on_screen` | for tiles `(0, 1)`, `(8, 1)`, `(0, 11)`, `(8, 11)`: the open panel's global rect is inside the viewport rect |

- [ ] **Step 2: Run to see it fail.** Run: `make check`. Expected: `FAIL` or script errors naming the missing menu.

- [ ] **Step 3: Implement.** Add `is_greyed(tile: Vector2i) -> bool` to `BoardView`: true in the building phase for an open tile that `can_build` rejects. Cache the grey tiles and refresh them on `Game.changed`, not every frame. `GameScreen` connects `tile_tapped` to the menu and `tower_chosen` to `build_tower`.

- [ ] **Step 4: Run to see it pass.** Run: `make check`. Expected: all `PASS`, exit 0.

- [ ] **Step 5: Look at it.** Screenshot the open menu and a board with greyed-out tiles. Grey tiles must be easy to tell apart from open ones.

- [ ] **Step 6: Commit** as "Add tap-to-build tower menu".

---

### Task 6: Review, phone test and PR

**Files:**
- Modify: `README.md` (one line on how to play and where the tweakable numbers are)

- [ ] **Step 1: Whole-branch review** as the execution skill describes, and fix what it finds.

- [ ] **Step 2: Deploy.** Run: `make android`. Expected: `Success`, and the app opens in the personal profile. If no phone is connected, ask the owner to plug it in.

- [ ] **Step 3: Owner plays a full game** and confirms: portrait both ways up, nothing under the camera cutout, creeps walk around towers, grey squares can't be tapped, a game can be won and lost, and Play starts over.

- [ ] **Step 4: Open the PR** to `main`, with `Closes` lines for #21 and the stories for Tasks 1-6. Don't merge it.

---

### Task 7: Wiki (after the PR is merged)

**Files:**
- Wiki pages only, through the `knowledge-base` skill.

- [ ] **Step 1: Add pages** for the concepts in the spec's Wiki section: grids and pathfinding, mazing, frame time (delta) and fixed steps, signals, and separating rules from visuals.

- [ ] **Step 2: Update existing pages** that describe the tap counter or landscape: GDScript basics, Scenes and nodes, UI controls and layout, Input events and touch, Resolution stretch and orientation, and Headless testing.

- [ ] **Step 3: Run every check in the `knowledge-base` skill.** Expected: no output. Push, confirm the new pages return 200, then close this story and #20.
