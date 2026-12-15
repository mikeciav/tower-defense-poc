# Tower Types Groundwork Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Prepare the game for several tower types: the basic tower becomes its own class using a shared attack, every type's numbers live in the config, the build menu lists types, and the screen draws a picture and an attack effect per type. The game plays exactly as before.

**Architecture:** Each tower type is a class in `scripts/rules/towers/` holding its own tile, level, coins spent and an attack object from `scripts/rules/attacks/`. There's no shared base class; all tower classes provide the same members, so `Game` treats them alike. `Game` creates towers through a type-to-class map and calls each tower once per step.

**Tech Stack:** Godot 4.7.2, GDScript, the existing `make check` / `make android`.

**Spec:** `docs/superpowers/specs/2026-12-14-tower-types-design.md` (story 1, #38)

## Global Constraints

- Gameplay doesn't change: same prices, damage, cooldowns, range, upgrades and refunds. Every existing test passes, with only renames.
- No shared base class for tower classes in this story. Attack classes may be shared between types.
- `game.gd` has no branch on tower type.
- Shared tower members (duck typing): `type: String`, `tile: Vector2i`, `level: int`, `spent: int`, `attack`, `reset() -> void`, `update(game: Game) -> void` (one fixed step).
- Signal `tower_attacked(type: String, from: Vector2, to: Vector2, power: float)` replaces `tower_fired`; tile units; `power` is 1.0 for every attack in this story.
- Build buttons stay on screen and tappable at the board's corners, by mouse and by touch.
- Damage stays whole numbers.
- No Claude attribution in commits or PRs. Never merge PRs. Phone installs only through `make android`.

## Review Focus

1. **A tower type in the menu without a class, or a class without config.** Expected: a test fails, not a crash in play. Pinned in Task 1 (every configured type builds; unknown types are refused).
2. **Upgrading or selling a tower reads another type's numbers.** Expected: each tower uses its own type's levels. Pinned in Task 1 with a test type.
3. **The build menu with several types runs off screen** at the top or bottom rows. Expected: every button is fully visible. Pinned in Task 2 with five fake types.
4. **Two attacks of the same kind sharing state** (one cooldown for all basic towers). Expected: each tower has its own attack object. Pinned in Task 1.
5. **A frame where a creep dies to one tower and another tower targets it.** Expected: no shot at a dead creep (as today). Already covered by `_test_no_shot_wasted_on_dead_creep`; it must still pass.

## Board Tracking

Plan tasks are sub-issues of #38. Move each to In progress / Done as it runs; commits use `Refs #N`.

## File Structure

| File | Responsibility |
|---|---|
| `scripts/rules/tower_type.gd` | Name, range and levels of one type (config data) |
| `scripts/rules/towers/basic_tower.gd` | The basic tower: bookkeeping + a `SingleTargetAttack` |
| `scripts/rules/attacks/single_target_attack.gd` | Cooldown, pick the creep closest to the exit, hit it |
| `scripts/rules/game_config.gd` | `tower_types: Dictionary[String, TowerType]` replaces `tower_levels` and `tower_range` |
| `scripts/rules/game.gd` | Type-aware build/upgrade/sell, calls towers each step, helpers attacks use |
| `scripts/tower_menu.gd`, `scenes/game_screen.tscn` | Build buttons made from the list of types |
| `scripts/board_view.gd` | Picture and effect per type |

---

### Task 1: Tower types in the rules

**Files:**
- Create: `scripts/rules/tower_type.gd`, `scripts/rules/towers/basic_tower.gd`, `scripts/rules/attacks/single_target_attack.gd`
- Delete: `scripts/rules/tower.gd` (replaced by `BasicTower`)
- Modify: `scripts/rules/game_config.gd`, `scripts/rules/game.gd`, `scripts/board_view.gd` (signal rename only)
- Test: `tests/test_tower_types.gd`; renames in `tests/test_combat.gd`, `tests/test_game.gd`, `tests/test_towers.gd`

**Interfaces:**
- Produces:
  - `class_name TowerType extends RefCounted`: `name: String`, `range: float`, `levels: Array[TowerLevel]`; `_init(display_name: String, tiles_range: float, type_levels: Array[TowerLevel])`.
  - `GameConfig.tower_types: Dictionary[String, TowerType]` with `"basic": TowerType.new("Tower", 1.5, <the three current levels>)`. `tower_levels` and `tower_range` are removed.
  - `Game.TOWER_CLASSES := {"basic": BasicTower}`.
  - `Game`: `signal tower_attacked(type: String, from: Vector2, to: Vector2, power: float)`; `tower_cost(type: String = "basic") -> int`; `can_afford_tower(type: String = "basic") -> bool`; `build_tower(tile: Vector2i, type: String = "basic") -> bool` (false for an unknown type); `tower_at(tile)` returns the tower object or `null`; `towers: Array` (untyped, any tower class); `stats_for(tower) -> TowerLevel`; `range_for(tower) -> float`; `target_for(from: Vector2, range: float) -> Creep` (closest to the exit, or null); `creep_position(creep: Creep) -> Vector2`; `damage(creep: Creep, amount: int) -> void` (removes it at 0 HP).
  - `class_name SingleTargetAttack extends RefCounted`: `cooldown_left: float`; `reset() -> void`; `update(tower, game: Game) -> void`.
  - `class_name BasicTower extends RefCounted`: `type := "basic"`, `tile`, `level := 1`, `spent`, `attack := SingleTargetAttack.new()`; `_init(at: Vector2i, cost: int)`; `reset()` and `update(game)` delegate to the attack.

- [ ] **Step 1: Rename in the existing tests.** `config.tower_levels` becomes `config.tower_types["basic"].levels`, and `tower_fired.connect(func(_from: Vector2, _to: Vector2)` becomes `tower_attacked.connect(func(_type: String, _from: Vector2, _to: Vector2, _power: float)`.
  Run: `make check`. Expected: failures naming `tower_types` and `tower_attacked`.

- [ ] **Step 2: Write `tests/test_tower_types.gd`:**

| Test | Assert |
|---|---|
| `_test_every_configured_type_builds` | for every key of `config.tower_types`: `Game.TOWER_CLASSES.has(key)`, and building it on an open tile gives a tower whose `type` is that key and whose `spent` is its level-1 cost |
| `_test_unknown_type_is_refused` | `build_tower(Vector2i(0, 3), "nonsense")` is false, coins unchanged, no tower |
| `_test_towers_use_their_own_type` | add a test type `"slow"` to the config (levels cost 7 / 9 / 11, range 1.0) and to a copy of the class map (`BasicTower` class, `type` set to `"slow"` after building); building costs 7, `upgrade_cost` is 9, `range_for` is 1.0, `stats_for` matches its levels |
| `_test_each_tower_has_its_own_attack` | two basic towers have different `attack` objects |
| `_test_attack_event` | a basic tower beside the route fires once at a 1-HP creep; `tower_attacked` carries `"basic"`, the tower's tile, the creep's position and power 1.0 |

  For `_test_towers_use_their_own_type`, `Game` reads its class map from `var tower_classes := TOWER_CLASSES.duplicate()`, so a test can add a type without touching the constant.
  Run: `make check`. Expected: `test_tower_types` fails with missing identifiers.

- [ ] **Step 3: Implement.** Move cooldown handling and targeting out of `Game._fire_towers` into `SingleTargetAttack.update`, using the `Game` helpers above. `Game._step` calls `tower.update(self)` for each tower in build order; `start_wave` calls `tower.reset()`. Leave the `TIME_TOLERANCE` comparison as it is.
  Run: `make check`. Expected: every test passes, with the 2 existing SKIP lines.

- [ ] **Step 4: Commit** with `Refs #<task story>`.

---

### Task 2: Build menu lists tower types

**Files:**
- Modify: `scripts/tower_menu.gd`, `scenes/game_screen.tscn`, `scripts/game_screen.gd`
- Test: `tests/test_building.gd`

**Interfaces:**
- Consumes: `Game.config.tower_types`, `tower_cost(type)`, `can_afford_tower(type)`, `build_tower(tile, type)`.
- Produces: `TowerMenu.open_build(tile: Vector2i, anchor: Vector2, options: Array[Dictionary])`, where each option is `{type, name, cost, affordable}`; `signal tower_chosen(tile: Vector2i, type: String)`; `TowerMenu.build_button(type: String) -> Button`. Buttons are created from the options each time the menu opens, in config order. The `%TowerButton` node is removed.

- [ ] **Step 1: Update `tests/test_building.gd`:** `_button` becomes `_menu.build_button("basic")`. Add `_test_menu_lists_every_type`: with five test types in the config (and the class map, all using `BasicTower`), opening the menu on each corner tile `(0, 0)`, `(10, 0)`, `(0, 16)` and `(10, 16)` shows five buttons, each fully inside the viewport, and tapping the third one builds that type. It runs by mouse and by touch, like the rest of the file.
  Run: `make check`. Expected: failures naming `build_button`.

- [ ] **Step 2: Implement.** If five buttons at the current height don't fit above or below a middle tile, shrink the button height and keep the tap target at least 72 px tall.
  Run: `make check`. Expected: all pass.

- [ ] **Step 3: Screenshot** the build menu with five types on a top-row and a bottom-row tile. Every button must be readable and on screen.

- [ ] **Step 4: Commit.**

---

### Task 3: Picture and effect per type, phone test, PR

**Files:**
- Modify: `scripts/board_view.gd`
- Test: `tests/test_screens.gd`

**Interfaces:**
- Consumes: `tower_attacked(type, from, to, power)`.
- Produces: `BoardView.TOWERS: Dictionary` (type → texture; `"basic"` is the current picture), `BoardView.EFFECTS: Dictionary` (type → method name that draws one effect; `"basic"` draws today's fading line).

- [ ] **Step 1: Add `_test_every_type_can_be_drawn`** to `tests/test_screens.gd`: every key of `GameConfig.new().tower_types` has an entry in `BoardView.TOWERS` and in `BoardView.EFFECTS`.
  Run: `make check`. Expected: it fails.

- [ ] **Step 2: Implement** the two dictionaries and use them in `_draw`. Run `make check`; expected all pass.

- [ ] **Step 3: Deploy and check.** Run: `make android`. Expected: `Success`. The owner confirms the game plays as before and the build menu shows "Tower - 10 coins".

- [ ] **Step 4: PR.** Open a PR to `main` with `Closes` for #38 and the task stories, noting that gameplay is unchanged. Don't merge it.
