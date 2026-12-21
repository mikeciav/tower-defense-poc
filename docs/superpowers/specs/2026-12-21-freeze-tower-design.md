# Freeze Tower - Design

**Date:** 2026-12-21
**Status:** Approved

**Why:** a support tower that slows creeps, so they spend longer in range of the other towers.

**From the owner:** splash range the same as the cannon (2 squares); a projectile twice as fast (0.25 s instead of 0.5 s); not much damage; slows the creeps it hits by 30% for 5 seconds.

| Level | Cost | Damage to each creep in the splash | Slow | Seconds between shots |
|---|---|---|---|---|
| 1 | 25 | 4 | 30% for 5 s | 1.6 |
| 2 | +35 | 6 | 40% for 5 s | 1.4 |
| 3 | +50 | 8 | 50% for 5 s | 1.2 |

*Claude's calls, approved by the owner:*
- **Upgrades** strengthen the slow (40%, 50%) and add a little damage and speed.
- **Slows don't stack:** a creep hit again has its 5 seconds restarted, and the strongest slow on it wins.
- **Visuals:** a light-blue ice ball on a flatter, faster arc; a blue splash ring; slowed creeps get an icy blue ring (a tint was tried first, but it turned red creeps purple, like tough creeps).
- **Auras** buff it like any tower.

**How it's built:** the freeze tower reuses the cannon's `SplashAttack` and `Bomb`, which gain an optional slow. Creeps get a slow that wears off. Their walking speed, and where bombs aim, use the slowed speed.
