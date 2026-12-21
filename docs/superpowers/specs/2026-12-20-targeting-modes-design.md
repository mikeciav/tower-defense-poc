# Targeting Modes - Design

**Date:** 2026-12-20
**Status:** Approved (#51)

**Why:** to let the player make towers work together, for example a sniper on the toughest creep while cannons hit the crowd.

**From the owner:**
- Five modes besides today's "closest to the exit": most health, least health, closest to the tower, farthest from the tower, farthest from the exit.
- The default is closest to the exit.
- Modes can't be changed during a wave, for now.
- The laser uses its mode to pick a creep, stays locked until that creep leaves range, then uses its mode again.
- The cannon and railgun use the mode too.
- The current mode is shown, highlighted, when the tower is tapped.

| Button | Targets the creep in range with... |
|---|---|
| First (default) | the least way left to the exit |
| Last | the most way left to the exit |
| Strong | the most health |
| Weak | the least health |
| Close | the shortest distance to the tower |
| Far | the longest distance from the tower |

*Claude's calls:*
- **Ties** go to the creep closest to the exit.
- **"Health"** means current health, so Weak finishes off damaged creeps.
- **A tower keeps its mode** when upgraded, and a new tower starts on First.
- **The laser also lets go when its creep dies.**
- **The tower menu** shows the six modes as a 3 x 2 grid of short-named buttons above Upgrade and Sell. Tapping one switches the mode and highlights it without closing the menu.

**How it's built:** each tower has a `targeting` mode, the shared "pick a target" function takes it, and every attack class passes its tower's mode, so all five towers get modes from one change. There's no other sensible structure.

**Not included:** changing modes during a wave, showing the mode on the board without tapping.
