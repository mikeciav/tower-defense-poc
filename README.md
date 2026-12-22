# tower-defense-poc

A tower defense game for Android (and later iOS), built with Godot 4 and GDScript.

## Quick start

1. Set up tools and your phone: [docs/setup.md](docs/setup.md)
2. `make check` — run headless tests
3. `make android` — build, install and launch on a USB-connected Android phone (personal profile only)

Or open the folder in Godot 4.7 and press F5 to run on desktop.

## How to play

Creeps walk from the blue square to the orange one. Between waves, tap a square to buy a tower and build a maze they have to walk around. Survive 15 waves without losing all 5 lives.

Every number worth tweaking (costs, wave sizes, tower range and so on) is in [scripts/rules/game_config.gd](scripts/rules/game_config.gd).
