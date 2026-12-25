# Flat Armor and Kill Bounties - Design

**Date:** 2026-12-21
**Status:** Approved

**Why:** the whole game could be won with a big maze of level-1 basic towers. Armor makes many small hits weaker in later waves, and bounties add income to make up for the harder game. Research: #70.

**From the owner:** go with flat armor; add more economy with a coin for every creep killed.

*Claude's calls, approved by the owner:*
- **Armor** subtracts from every hit: 0 for waves 1-5, then +1 every 2 waves: 1 at waves 6-7, 2 at 8-9, up to 5 at wave 15. (First tried at +1 every wave; the owner halved it after the balance search found no winning plan.) Tough creeps have +2 more at any wave. Every hit still does at least 1 damage.
- **The freeze tower and Bank Robber pierce armor,** since their job isn't damage. The laser's ramp climbs over armor on its own.
- **Bounties:** 1 coin for killing a normal or fast creep, 2 for a tough one. Leaked creeps pay nothing.
- **Round reward** stays 30 until the balance search says otherwise.
- **Balance target:** a maze of only basic towers loses; a mixed defense with upgrades wins. Checked by the search in the background, without blocking the PR.

**How it's built:** creeps get their armor when they enter (like their health). `Game.damage()` subtracts armor unless the attack pierces, and pays the bounty when a creep dies. Every attack already goes through it.
