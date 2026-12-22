# Aura Towers - Design

**Date:** 2026-12-20
**Status:** Approved

**Why:** to make where towers are clustered matter: a few well-placed auras can strengthen a whole section of the maze.

**From the owner:**
- Two aura towers: Speed Aura (nearby towers attack faster) and Damage Aura (nearby towers deal more damage).
- Range 2 squares, then 3 and 4 with upgrades, with a bigger bonus at each level.
- Auras only give passive buffs and never attack.
- Auras of the same kind stack (changed later: they don't).

| Aura | Level 1 | Level 2 | Level 3 |
|---|---|---|---|
| Speed (attacks per second) | +20%, 2 squares | +35%, 3 squares | +50%, 4 squares |
| Damage | +20%, 2 squares | +35%, 3 squares | +50%, 4 squares |

*Claude's calls (and later owner changes):*
- **Price** 25, then +35 and +50, following the rule that new towers cost at least twice the basic tower.
- **Range is a square (owner):** a tower up to the range away across, down or diagonally is buffed, so level 1 covers a 5 x 5 area, level 2 7 x 7 and level 3 9 x 9. The first version used a circle; the owner wanted diagonals two away included.
- **No stacking (owner, 2026-12-21):** if several auras of one kind reach a tower, only the strongest counts. The first version added them up (two +20% auras gave +40%); this changed with the Bank Robber tower, so speed auras can't multiply its income. A +20% speed bonus divides each cooldown by 1.2.
- **Auras are walls** like any tower, and don't buff other auras.
- **Buffs apply wherever damage and attack speed are used:** the laser's hits and ramp, the cannon's bomb (it keeps the bonus it had at launch), and every creep on a railgun line. Damage stays a whole number, rounded.
- **Visuals:** tapping an aura shows the square it covers. Buffed towers show a small badge. Aura menus have no targeting buttons.

**How it's built:** `Game.stats_for(tower)`, which every attack already uses, returns the tower's level stats with the auras around it applied. So every tower is buffed from one change. Aura towers have no attack.
