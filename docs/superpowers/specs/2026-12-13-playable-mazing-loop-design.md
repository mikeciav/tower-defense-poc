# Playable Mazing Loop - Design

**Date:** 2026-12-13
**Status:** Approved

Items marked *(Claude's call)* were not decided by the owner. They are proposals to check while reading.

## Intent

The first playable version of the game. Creeps walk north to south, and the player builds towers in their path, so tower placement shapes the route (**mazing**). This is a learning project: the goal is a small, complete loop that is easy to change and experiment with, not a polished or balanced game.

The longer-term inspiration is StarCraft's Sunken Defense: stationary towers plus units that can move around or be fixed to one spot. Units are the next project, not this one.

## Goals

- A complete loop: home screen → build → wave → build → ... → win or lose → home screen.
- Mazing that works: creeps always take the shortest open route around the towers.
- Rules that can be tested with `make check`, without a screen.
- Costs, rewards, wave sizes and combat numbers in one file, so they are easy to tweak.
- Wiki updated with the new concepts, in the owner's voice.

## Non-goals

- Movable units, more tower or creep types, upgrades, selling towers.
- Building during a wave.
- Sound, real artwork, saved progress, difficulty balancing, iOS, CI.

## Anti-goals

- The player can trap or fully wall off the creeps.
- Game rules scattered across scenes, so that changing one means hunting for it.

## The game

### Screens

```
┌──────────────────┐      ┌──────────────────┐
│                  │      │ Wave 1/3 ♥5 ◎50  │
│  You won!        │      │ . . . . S . . . .│  S = start
│  Tower Defense   │      │ T T T T T T T . T│  T = tower
│                  │ ───► │ . . . . . . . . .│  . = empty square
│     [ Play ]     │ ◄─── │ T . T T T T T T T│
│                  │      │ . . . . . . . . .│
│                  │      │ . . . . E . . . .│  E = exit
│                  │      │ [ Start wave 1 ] │
└──────────────────┘      └──────────────────┘
```

(Rows are shortened here; the real board is taller.)

- **Home screen:** the game's name and one **Play** button, which starts a fresh game. After a game, it also shows "You won!" or "You lost".
- **Game screen:** current wave, lives and coins at the top; the board in the middle; a **Start wave N** button at the bottom, hidden while a wave is running.
- **Orientation:** sensor portrait (upright or upside down, never landscape). Base resolution 720×1280, keeping the current `canvas_items` / `expand` stretch settings. Taller phones show more space around the board. The HUD stays clear of the camera cutout, using the safe area the phone reports.

### Board and path

- 9 columns × 12 rows of square tiles *(Claude's call)*.
- Creeps enter at the middle tile of the top row (**start**) and leave at the middle tile of the bottom row (**exit**). Neither can be built on *(Claude's call)*.
- Creeps can move diagonally, but only when both tiles beside the cut are free, so they can't squeeze between two towers that touch at the corners. *(Changed after the first phone test: without diagonals, creeps walked straight at a wall and then along it, which looked odd.)*
- They follow the shortest open route from start to exit. The route is recalculated every time a tower is built. Since building only happens between waves, it can't change during a wave, and every creep in a wave walks the same route.

### Building (only between waves)

1. Tap an empty square. A small menu pops up next to it, listing each tower type with its price. There is one type for now. The menu stays fully on screen, even for squares at the edge.
2. Tap the tower to build it. The coins are deducted, the menu closes, and the route and greyed-out squares update.
3. Tapping anywhere outside the menu closes it, and that tap does nothing else. This includes taps on greyed-out squares, towers and other empty squares. Starting a wave also needs the menu closed first.

- A tower the player can't afford is shown disabled in the menu.
- **Squares that would leave no route from start to exit are greyed out and can't be tapped.** They are re-checked after every tower placed.
- During a wave, taps on the board do nothing and no squares are greyed out.
- Towers are permanent for the rest of the game.

### Waves and combat

- **Start wave N** starts the next wave. Creeps enter one at a time at a fixed interval.
- Creeps have HP and are removed when it reaches 0. Towers deal damage.
- A tower attacks on its own: when its cooldown is ready, it hits the creep in range that is closest to the exit along the route. The hit is instant, shown as a brief line from tower to creep *(Claude's call: no projectiles yet)*.
- A creep that reaches the exit disappears and costs 1 life.
- **The round is over** when every creep in the wave has entered and none are left on the board. Finishing a round pays coins. Killing creeps pays nothing.
- **Lose:** lives reach 0. The game ends immediately.
- **Win:** wave 3 ends with at least 1 life left.

### Rule details *(Claude's calls)*

- **Wave display:** shows the wave being prepared or played, so it reads 1/3 before and during wave 1, then 2/3 once wave 1 is finished.
- **Creep movement is continuous** along the route, from the center of the start tile to the center of the exit tile. A creep leaks when it reaches the exit tile's center.
- **The simulation runs in small fixed steps** (1/60 s), however long a frame takes. This is what keeps results independent of frame rate.
- **Order within a step:** creeps enter, creeps move, leaks are counted, towers fire, then the round-over check. A creep that reaches the exit counts as a leak, even if a tower was about to fire.
- **Towers start each wave ready to fire,** and the cooldown always runs down, with or without a target. Towers fire in the order they were built. A creep killed by one tower can't be targeted by the next, so no shots are wasted.
- **Losing beats winning:** if the last creep of wave 3 takes the last life, the game is lost.
- **Wave 3 pays no coins,** since the game is over.
- **Play resets everything:** towers, coins, lives and wave.

### Starting numbers

All in one file. Only the creep HP, tower damage, lives and number of waves come from the owner; the rest are *(Claude's call)* and meant to be tweaked.

| Setting | Value |
|---|---|
| Lives | 5 |
| Starting coins | 50 |
| Tower cost | 10 |
| Coins per finished round | 30 |
| Creeps per wave | 5, 8, 12 |
| Time between creeps | 0.8 s |
| Creep HP | 20 |
| Creep speed | 2 tiles/s |
| Tower damage | 10 |
| Tower range | 1.5 tiles, center to center |
| Tower cooldown | 1 s |

With no towers, wave 1 takes exactly all 5 lives, so doing nothing loses.

### Look

Simple flat shapes made for this project (SVG): a tower, a creep, and distinct colors for empty, greyed-out, start and exit tiles. No third-party art, so there are no licenses to track *(Claude's call)*.

## Approaches considered

1. **Rules separate from visuals (chosen).** Plain GDScript classes own the grid, route, coins, lives, waves and combat. Scenes draw that state and pass taps along, like a service layer behind thin controllers. Rules can be tested headless, and units get a solid base later. It costs a few more files up front.
2. **Logic inside the scenes.** This is typical of beginner Godot tutorials. It has fewer files and is faster to get on screen, but rules end up scattered and hard to test.

The owner chose 1. For the route, both would use Godot's built-in `AStarGrid2D`. Godot's free-form navigation system was ruled out, since it isn't built around squares and makes a blocked-path check awkward.

## Constraints

- Godot 4.7.2, GDScript, the existing `make check` and `make android` workflow.
- Rules classes don't depend on nodes, scenes, input or real time. Time is passed in as a number of seconds, so tests can step through a wave instantly and get the same result every time.
- Results must not depend on frame rate: a slow frame can't let a creep skip past a tower's range or the exit.
- Touch arrives as emulated left clicks (existing project setting). Handle clicks only, so one tap counts once.
- The current tap counter screen and its test are replaced. The settings test, which asserts landscape and 1280×720, changes with them.
- On-device installs go through `make android`, which targets Android user 0 only.

## Testing

- **Headless tests for the rules:** the route bends around towers; blocking squares are detected, including the last gap in a wall; the start and exit can't be built on; coins are spent and refused correctly; a creep dies at 0 HP; towers respect range and cooldown and pick the creep closest to the exit; leaks cost lives; round end, reward, win and lose.
- **Headless tests for the screens:** a tap opens the menu on an open square and not on a greyed-out one; buying places a tower; the start button appears and disappears; the end of a game returns to the home screen with the right message, and Play starts fresh.
- **On the phone:** the owner plays a full game.

## Wiki

New concepts to cover: grids and pathfinding (A*), mazing and the no-block rule, frame time (delta), signals, and separating rules from visuals. Existing pages that describe the tap counter or landscape are updated. Final page list is decided at that point.

## Left to the builder

- File and class names, and how the rules are split between them.
- Tile size, colors, fonts and exact layout.
- How the rules tell the scenes that something changed.
