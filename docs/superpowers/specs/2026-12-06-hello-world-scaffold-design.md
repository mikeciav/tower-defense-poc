# Hello World Scaffold — Design

**Date:** 2026-12-06
**Status:** Draft, awaiting review

## Goal

Create the minimal Godot project that the tower defense game will be built on, and get it running on the developer's Google Pixel. Gameplay, art, and sprites are out of scope.

**Done when:** the developer taps an app icon on the Pixel and sees a landscape screen titled "Tower Defense POC" with a counter that increments on every tap.

## Context

- Developer background: Java backend, some Python; no prior mobile or game dev experience.
- Engine: Godot 4 (latest stable) with GDScript. Chosen over Kotlin Multiplatform because KMP/Compose provides no game engine features (game loop, sprites, pathfinding, input on a world map).
- Target device for this milestone: Google Pixel (Android). iOS is deferred.
- Nothing is installed yet except Homebrew and OpenJDK 17. All tooling is set up as part of this work.
- Work is tracked on the GitHub project board: https://github.com/users/mikeciav/projects/1

## Toolchain

Installed via Homebrew on macOS (Apple Silicon):

| Tool | Purpose |
|---|---|
| Godot 4 (latest stable) | Editor and headless CLI |
| OpenJDK 25 | Used by Godot for Android signing/export (developer's choice; see Risks) |
| Android command-line tools | Provides `sdkmanager` |
| SDK packages: `platform-tools`, `build-tools`, `platforms;android-<API Godot targets>` | `adb` for deploy, `apksigner`, platform jars |
| Godot export templates (matching the editor version) | Prebuilt Android app shell Godot packages the game into |
| Debug keystore | Signs debug APKs; lives outside the repo |

Godot's editor settings are pointed at the JDK 25 home and the Android SDK path.

## Project Layout

```
project.godot          # engine settings
scenes/main.tscn       # the single screen
scripts/main.gd        # tap counter logic
export_presets.cfg     # Android export preset (no secrets)
Makefile               # `make android`, `make check`
.gitignore             # .godot/ cache, build output, export credentials
docs/setup.md          # how to reproduce the toolchain from scratch
```

Godot 4 stores sensitive export values (keystore passwords) in `.godot/export_credentials.cfg`, which is ignored along with the rest of `.godot/`.

## Project Settings

- **Orientation:** landscape (sensor landscape, so it flips with the phone).
- **Base resolution:** 1280×720, stretch mode `canvas_items`, aspect `expand`.
- **Renderer:** Compatibility (OpenGL ES 3) — widest device support, recommended for 2D mobile.
- **Touch:** "emulate mouse from touch" left on (Godot default), so the same input path works in the desktop editor and on the phone.

## The App

`main.tscn` contains a full-screen `Control` with a centered title label ("Tower Defense POC") and a counter label ("Taps: 0"). `main.gd` handles tap/click input anywhere on screen and increments the counter. This proves rendering, input, and the deploy pipeline.

## Deploy Flow

1. **Editor one-click deploy:** with the Pixel connected over USB and USB debugging enabled, click the Android icon in Godot's top-right toolbar; Godot exports, installs, and launches the app. Requires the `export/android/force_system_user` editor setting (set by `tools/setup-godot-android.sh`) so it installs for the personal profile only.
2. **CLI:** `make android` exports a debug APK to `build/android/` using Godot headless, then runs `adb install -r` and launches the app's activity.

The developer must enable Developer Options and USB debugging on the Pixel and accept the "Allow USB debugging" prompt; this is the only manual step.

## Testing

- `make check` runs the project headless (`godot --headless --quit-after <frames>`) and fails if any script errors are reported.
- No unit-test framework yet (YAGNI); GUT or gdUnit4 will be added when there is real game logic.
- Acceptance is the on-device check in **Goal**.

## Deferred (to be filed as issues on the board)

- **iOS export:** requires full Xcode and Apple signing (free Apple ID with 7-day re-sign, or paid developer account). Adds an iOS export preset only; no changes to the files above.
- **CI build:** GitHub Actions producing an APK on each push.

## Risks

- **JDK 25 vs Godot's documented JDK 17.** For the prebuilt-template export used here, Java is only used for signing, so JDK 25 is expected to work and will be verified during setup. If export fails because of the JDK, fall back to the already-installed JDK 17 for Godot. A future "Gradle build" export (needed for Android plugins like ads/IAP) may require revisiting this if Godot's bundled Gradle version does not support JDK 25.
