# Upgrading and Selling Towers - Design

**Date:** 2026-12-14
**Status:** Approved (#32)

**Why:** to give coins a second use besides building, and to let the player reshape a maze as the waves get tougher.

**From the owner:** 3 levels. Upgrades cost 15 (to level 2) and 20 (to level 3). Each level attacks a little faster and does more damage. Selling refunds 50% of everything paid for the tower, including upgrades.

| Level | Upgrade cost | Total paid | Damage | Seconds between shots | Damage per second | Sells for |
|---|---|---|---|---|---|---|
| 1 | - | 10 | 10 | 1.0 | 10 | 5 |
| 2 | 15 | 25 | 15 | 0.85 | 17.6 | 12 |
| 3 | 20 | 45 | 22 | 0.72 | 30.6 | 22 |

- **Why these numbers:** a new tower adds 1 damage per second per coin. Upgrades add about 0.5-0.65 per coin, so they only pay off where a tower covers much more of the route than a new one would: where the maze passes it two or three times, or once the board is full.
- **History:** the first version made upgrades as good as or better than building (level 2: 20 damage every 0.8 s; level 3: 33 every 0.66 s). In play, a few maxed-out towers in straight lines beside the path won the game, so mazing didn't matter. Simulations confirmed it, and showed that tougher creeps hurt lines and mazes equally, so they couldn't fix it. Smaller upgrade steps did: upgraded lines now lose, and a maze still wins without a leak.
- **Tests:** the line strategy that beat the first version (found by a search) must now lose, and the known winning maze must still win.
- Tapping a tower between waves opens a menu with **Upgrade** (or "Max level") and **Sell**. Upgrading is disabled when it isn't affordable.
- Refunds round down. Range is 1.5 for every level.
- Upgrading and selling only happen between waves, like building. Selling frees the square, and the route and grey squares update.
- Small dots on a tower show its level.
- Levels are data in `GameConfig`, so future tower types can have their own.

**Approaches:** levels as data in the config (chosen), or one class per level. Levels only differ by three numbers, so classes would add nothing.

**Not included:** upgrading range, more tower types, selling during a wave.
