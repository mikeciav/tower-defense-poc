# Creep Types and 5 Waves - Design

**Date:** 2026-12-13
**Status:** Approved (#30)

**Why:** with one kind of creep, every wave plays the same. Tougher and faster creeps make tower placement matter more.

**From the owner:** 5 waves, a creep with twice the health that moves a bit slower, and a low-health creep that moves 2.5x as fast.

| Creep | Health | Speed (tiles/s) | Look |
|---|---|---|---|
| normal | 50 | 2 | red |
| tough | 100 | 1.4 | bigger and darker |
| fast | 25 | 5 | smaller and yellow |

| Wave | normal | fast | tough |
|---|---|---|---|
| 1 | 5 | | |
| 2 | 8 | | |
| 3 | 6 | 4 | |
| 4 | 6 | | 4 |
| 5 | 6 | 5 | 5 |

- Types are spread evenly through a wave, so fast creeps overtake slow ones. Towers keep targeting the creep closest to the exit.
- A creep that has been hit shows a small health bar.
- Any leak costs 1 life. Coins per round are unchanged.
- Creep types and waves are data in `GameConfig`. Adding a type means adding an entry there and a picture in `BoardView`.
- Health is 2.5x what was first planned (20/40/10). The owner asked for more health, and simulated games agreed: at the original numbers, towers placed at random near the path won 40 of 40 games. At 2.5x they win about a third, and a sensible layout still wins. Bigger waves and tighter spacing made little difference.

**Approaches:** types as data (chosen), or one class per creep type. Types only differ by numbers and a picture, so classes would add files without adding anything. That can change once a creep needs its own behavior.

**Not included:** different rewards or leak costs per type, new towers.
