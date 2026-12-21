# Tower Types - Design

**Date:** 2026-12-14
**Status:** Approved (may be revised as towers are built)

Items marked *(Claude's call)* are proposals, not the owner's decisions.

## Intent

Four new towers that each attack differently, so tower choice and placement become part of the strategy alongside the maze. This is still a learning project: the work is also a chance to see how much code per-type classes duplicate, and to clean that up deliberately.

## From the owner

- **Cannon:** splash damage to every creep within 2 squares of where the shot lands. Attacks slower than the basic tower.
- **Railgun:** damages every creep along a straight line 5 squares long. Attacks slower than the basic tower.
- **Sniper:** very long range and high damage, but attacks much slower than every other tower.
- **Laser:** steady damage over time (for example a point of damage every half second) that increases the longer it stays locked on one creep, like in Defense Grid.
- All five towers are available from wave 1.
- **The new towers are more expensive than the basic tower.** Each of cannon, railgun, sniper and laser costs clearly more to build than a basic tower (at least twice as much), and their upgrades cost more too. Balancing may move prices, but never below that.
- Code structure: one class per tower type, each using an attack strategy that types can share (the owner's combination of approaches 1 and 3). Start without a shared base class for towers, see what is still duplicated, then clean it up.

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
- **Instant hits:** the cannon's splash is centered on the target's position when it fires. The railgun hits every creep within half a square of its line, including creeps beyond the target. Range is measured to a creep's position on the route, as now *(Claude's call)*.
- **State lives in the tower:** each tower object keeps its own cooldown (and the laser its target and time held), reads its numbers from `GameConfig`, and resets at the start of each wave. `Game` calls each tower once per step *(Claude's call)*.
- **The attack signal** becomes `tower_attacked(type, from, to, power)`: `to` is where the effect ends (the splash center, the railgun line's end, the target), and `power` is the laser's current multiplier (1 for others). The laser emits it every tick, and `BoardView` keeps its line on screen until the next tick, so it stays steady while locked and disappears when released *(Claude's call)*.

## Starting numbers *(Claude's call, to be tuned by simulation)*

| Tower | Price | Range | Damage | Seconds between attacks | Upgrade prices |
|---|---|---|---|---|---|
| Basic | 10 | 1.5 | 10 | 1.0 | 15, 20 (unchanged) |
| Cannon | 20 | 2.0 | 12 to each creep within 2 squares of the target | 1.6 | 30, 40 |
| Railgun | 25 | 2.5 to pick a target | 20 to each creep on a 5-square line from the tower through the target | 2.0 | 35, 50 |
| Sniper | 25 | 5.0 | 45 | 3.0 | 35, 50 |
| Laser | 25 | 2.0 | 4 every 0.5 s, growing the longer it holds one creep, up to 4x | every 0.5 s | 35, 50 |

- **Railgun line:** starts at the tower, passes through the target's center and stops 5 squares from the tower. A creep is hit if its center is within half a square of the line *(Claude's call)*.
- **Laser ramp:** the multiplier steps up by 1 with every hit on the same creep: 1x, 2x, 3x, then 4x. (Originally it stepped up once per second; measured in play, a creep walking past was only in range for about 1.7 s, so the laser never got past 2x.) Whole steps keep damage a whole number, like all other damage *(Claude's call)*. It resets when the laser switches creeps, when its creep dies (whoever kills it) or leaves range, and at the start of each wave. The owner's example of "a point every half second" was raised to 4, since at 1 the laser would do far less than a basic tower that costs less than half as much *(Claude's call)*.
- **Laser levels** raise the base damage per tick; the tick stays 0.5 s and the ramp stays 1x to 4x *(Claude's call)*.
- Upgrades for the new types follow the basic tower's pattern (more damage, slightly faster), with exact values set during balancing.

## Approaches considered

1. **One class per attack kind** (strategy pattern), with stats in config. Proposed by Claude.
2. **One `match` on tower type inside `game.gd`.** Rejected by the owner: not scalable.
3. **One class per tower type.** Basic and sniper attack the same way, so on its own this would duplicate attack code.

**Chosen (the owner's combination of 1 and 3):** one class per tower type, each holding an attack object (composition). Types that attack the same way share an attack class: basic and sniper both use single-target attacks with different numbers. What is still repeated is each tower's bookkeeping (tile, level, coins spent). That is reviewed after all five exist.

## Structure

- `scripts/rules/towers/`: one class per type (`basic_tower.gd`, `cannon_tower.gd`, `railgun_tower.gd`, `sniper_tower.gd`, `laser_tower.gd`). Each holds its tile, level and coins spent, and an attack object. There's no shared base class at first; every class has the same set of functions, so the game can treat them alike.
- `scripts/rules/attacks/`: one class per kind of attack: `single_target_attack.gd` (basic, sniper), `splash_attack.gd` (cannon), `line_attack.gd` (railgun), `beam_attack.gd` (laser, which remembers its target and how long it has held it). An attack decides who gets hit and for how much; it is tested on its own.
- `game_config.gd` holds every type's price, range and levels, keyed by type name, as with creep types.
- `game.gd` asks each tower to attack each step and stays free of type-specific branches.
- The attack signal carries what the screen needs to draw each effect (type, start, end), and `BoardView` draws an effect per type: an explosion ring, a straight beam, a long tracer, a steady laser line that thickens as it ramps.
- The build menu lists every type with its price; unaffordable ones are disabled.

## Balance checks *(Claude's call)*

**Measure:** creeps leaked over the default 10-wave game. **Win:** fewer than 5 leaks. Strategies come from the same search used so far, which builds and upgrades in the best order it can find.

- **Kept as tests, re-checked after each tower:** a careful wave 1 is perfect, a good maze wins, and upgraded straight lines lose. "Straight lines" now means towers of **any** type limited to the columns beside the path, so a line of snipers counts too.
- **Each new tower has a situation where it beats basic towers for the same coins,** shown by a small fixed setup with a test:
  - Cannon: a clump of creeps.
  - Railgun: creeps walking down a straight corridor toward it.
  - Sniper: creeps passing 3-5 squares away.
  - Laser: a tough creep held in range for several seconds.
- **No single type wins alone:** the search, limited to one type, can't find a win. This is a simulation run once per balance pass, reported in the PR. It isn't a test, because searches take minutes.

## Stories (one PR each, played on the phone before merging)

1. **Groundwork:** tower type config, the basic tower as its own class, build menu listing types, per-type pictures and attack effects in `BoardView`. The game plays the same as before.
2. **Cannon.** 3. **Railgun.** 4. **Sniper.** 5. **Laser.** Each with tests, picture, effect, balance check and wiki page.
6. **Balance pass** across all five types.
7. **Duplication review and clean-up** of what the tower classes still repeat (tile, level, coins spent): a shared base class or a shared component, with the owner choosing after seeing the code.

## Left to the builder

- Exact function names shared by the tower classes.
- Colors and shapes of pictures and effects.
- Menu layout details, as long as every button stays on screen and tappable.
