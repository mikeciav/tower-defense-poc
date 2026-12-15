# Upgrading and Selling Towers - Design

**Date:** 2026-12-14
**Status:** Approved (#32)

**Why:** to give coins a second use besides building, and to let the player reshape a maze as the waves get tougher.

**From the owner:** 3 levels. Upgrades cost 15 (to level 2) and 20 (to level 3). Each level attacks a little faster and does more damage. Selling refunds 50% of everything paid for the tower, including upgrades.

| Level | Upgrade cost | Total paid | Damage | Seconds between shots | Damage per second | Sells for |
|---|---|---|---|---|---|---|
| 1 | - | 10 | 10 | 1.0 | 10 | 5 |
| 2 | 15 | 25 | 20 | 0.8 | 25 | 12 |
| 3 | 20 | 45 | 33 | 0.66 | 50 | 22 |

- **Why these numbers:** the owner asked what the point of upgrading is if a bigger maze is always better. A new tower adds 1 damage per second per coin. Level 2 matches that, and level 3 beats it (1.25 per coin), so upgrading wins wherever a tower covers more of the route than a new tower would. Concentrating on the best spots competes with spreading out.
- **Check:** a search for the best strategy is allowed to both build and upgrade. The numbers stand only if the strategy it finds uses both.
- Tapping a tower between waves opens a menu with **Upgrade** (or "Max level") and **Sell**. Upgrading is disabled when it isn't affordable.
- Refunds round down. Range is 1.5 for every level.
- Upgrading and selling only happen between waves, like building. Selling frees the square, and the route and grey squares update.
- Small dots on a tower show its level.
- Levels are data in `GameConfig`, so future tower types can have their own.

**Approaches:** levels as data in the config (chosen), or one class per level. Levels only differ by three numbers, so classes would add nothing.

**Not included:** upgrading range, more tower types, selling during a wave.
