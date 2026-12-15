# Tower Types - Design

**Date:** 2026-12-14
**Status:** Draft, awaiting review

Items marked *(Claude's call)* are proposals, not the owner's decisions.

## Intent

Four new towers that each attack differently, so tower choice and placement become part of the strategy alongside the maze. This is still a learning project: the work is also a chance to see how much code per-type classes duplicate, and to clean that up deliberately.

## From the owner

- **Cannon:** splash damage to every creep within 2 squares of where the shot lands. Attacks slower than the basic tower.
- **Railgun:** damages every creep along a straight line 5 squares long. Attacks slower than the basic tower.
- **Sniper:** very long range and high damage, but attacks much slower than every other tower.
- **Laser:** steady damage over time (for example a point of damage every half second) that increases the longer it stays locked on one creep, like in Defense Grid.
- All five towers are available from wave 1.
- Code structure: one class per tower type. Start without a shared base class, measure the duplication, then clean it up with inheritance or composition.

## Goals

- Five tower types, each with its own price, 3 levels, picture and attack effect.
- Each tower is the best choice in some situation, and no single type wins the game on its own.
- Mazing still matters: a good maze still beats towers placed along a straight path.
- The rules stay testable without a screen. Every attack behavior has headless tests.

## Non-goals

- Unlocking towers over time, tower targeting options (first/strongest/closest), creeps that resist certain towers, new creep types.

## Anti-goals

- One tower type that is simply the best everywhere.
- `game.gd` growing a branch for every tower type.

## Rules for every tower

- A tower picks a target the same way as today: the creep in range closest to the exit *(Claude's call)*. The laser is the exception: it keeps its target until that creep dies or leaves range.
- Shots pass over towers. Walls don't block attacks.
- Building, upgrading and selling work as today, with prices and levels per type. Selling refunds 50% of everything paid.
- Upgrades add damage and speed in smaller steps than building, as now. Range doesn't change with level.

## Starting numbers *(Claude's call, to be tuned by simulation)*

| Tower | Price | Range | Damage | Seconds between attacks | Upgrade prices |
|---|---|---|---|---|---|
| Basic | 10 | 1.5 | 10 | 1.0 | 15, 20 (unchanged) |
| Cannon | 20 | 2.0 | 12 to each creep within 2 squares of the target | 1.6 | 30, 40 |
| Railgun | 25 | 2.5 to pick a target | 20 to each creep on a 5-square line from the tower through the target | 2.0 | 35, 50 |
| Sniper | 25 | 5.0 | 45 | 3.0 | 35, 50 |
| Laser | 25 | 2.0 | 1 every 0.5 s, growing the longer it holds one creep, up to 4x after 3 s | continuous | 35, 50 |

- **Railgun line:** starts at the tower, passes through the target's center and stops 5 squares from the tower. A creep is hit if its center is within half a square of the line *(Claude's call)*.
- **Laser ramp:** damage per tick = base x (1 + seconds locked), capped at 4x. Switching to a new creep resets it.
- Upgrades for the new types follow the basic tower's pattern (more damage, slightly faster), with exact values set during balancing.

## Approaches considered

1. **One class per attack kind** (strategy pattern), with stats in config. Proposed by Claude.
2. **One `match` on tower type inside `game.gd`.** Rejected by the owner: not scalable.
3. **One class per tower type (chosen by the owner).** Basic and sniper attack the same way, so there will be duplication. The plan measures it after all five exist and cleans it up with inheritance or composition.

## Structure

- `scripts/rules/towers/`: one class per type (`basic_tower.gd`, `cannon_tower.gd`, `railgun_tower.gd`, `sniper_tower.gd`, `laser_tower.gd`). Each one holds its tile, level and coins spent, and decides who it hits each step. There's no shared base class at first; every class has the same set of functions, so the game can treat them alike.
- `game_config.gd` holds every type's price, range and levels, keyed by type name, as with creep types.
- `game.gd` asks each tower to attack each step and stays free of type-specific branches.
- The attack signal carries what the screen needs to draw each effect (type, start, end), and `BoardView` draws an effect per type: an explosion ring, a straight beam, a long tracer, a steady laser line that thickens as it ramps.
- The build menu lists every type with its price; unaffordable ones are disabled.

## Balance checks

The tests that guard the current balance stay and are re-checked after each tower: a careful wave 1 is perfect, a good maze wins, and upgraded straight lines lose. New checks, run as simulations and kept as tests where practical:

- Each new tower outperforms the basic tower for the same coins in its own situation (cannon against groups, railgun down a long straight corridor, sniper covering creeps that pass far away, laser against tough creeps).
- No single type can win the default game alone, in a maze or in straight lines.

## Stories (one PR each, played on the phone before merging)

1. **Groundwork:** tower type config, the basic tower as its own class, build menu listing types, per-type pictures and attack effects in `BoardView`. The game plays the same as before.
2. **Cannon.** 3. **Railgun.** 4. **Sniper.** 5. **Laser.** Each with tests, picture, effect, balance check and wiki page.
6. **Balance pass** across all five types.
7. **Duplication review and clean-up** (inheritance or composition), with the owner choosing after seeing the duplicated code.

## Left to the builder

- Exact function names shared by the tower classes.
- Colors and shapes of pictures and effects.
- Menu layout details, as long as every button stays on screen and tappable.
