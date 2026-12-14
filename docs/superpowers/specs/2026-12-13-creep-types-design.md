# Creep Types and 10 Waves - Design

**Date:** 2026-12-13
**Status:** Approved (#30)

**Why:** with one kind of creep, every wave plays the same. Tougher and faster creeps make tower placement matter more.

**From the owner:** 5 waves at first, then more so there are enough coins to build a real maze, a creep with twice the health that moves a bit slower, and a low-health creep that moves 2.5x as fast.

| Creep | Health | Speed (tiles/s) | Look |
|---|---|---|---|
| normal | 50 | 2 | red |
| tough | 100 | 1.4 | bigger and darker |
| fast | 35 | 5 | smaller and yellow |

| Wave | normal | fast | tough |
|---|---|---|---|
| 1 | 5 | | |
| 2 | 8 | | |
| 3 | 6 | 4 | |
| 4 | 6 | | 4 |
| 5 | 6 | 5 | 5 |
| 6 | 10 | 6 | |
| 7 | 8 | | 6 |
| 8 | 8 | 15 | |
| 9 | 6 | | 12 |
| 10 | 10 | 10 | 15 |

- Types are spread evenly through a wave, so fast creeps overtake slow ones. Towers keep targeting the creep closest to the exit.
- From wave 6, each wave adds 40% of the base health, so wave 10 is at 3x. Without this, mazing never paid off: rows of towers beside a straight path won every wave. Now those rows lose and a winding maze wins.
- After playing, the owner asked for one more hit on fast creeps, more towers at the start and creeps closer together: 70 starting coins (7 towers, the fewest that make a perfect wave 1 realistic) and 0.65 s between creeps.
- A creep that has been hit shows a small health bar.
- Any leak costs 1 life. Coins per round are unchanged (30).
- Creep types and waves are data in `GameConfig`. Adding a type means adding an entry there and a picture in `BoardView`.
- Health is 2.5x what was first planned (20/40/10). The owner asked for more health, and simulated games agreed: at the original numbers, towers placed at random near the path won 40 of 40 games. At 2.5x they won about a third, and a sensible layout still wins. Bigger waves and tighter spacing made little difference.

**Approaches:** types as data (chosen), or one class per creep type. Types only differ by numbers and a picture, so classes would add files without adding anything. That can change once a creep needs its own behavior.

**Not included:** different rewards or leak costs per type, new towers.
