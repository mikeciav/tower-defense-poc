# Hello World Scaffold Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A Godot 4 project with one landscape screen ("Tower Defense POC" + tap counter) that builds from the CLI and runs on the developer's Google Pixel.

**Architecture:** Plain Godot project at the repo root. One scene (`scenes/main.tscn`) with one script (`scripts/main.gd`). Headless GDScript test scripts (no framework) run through a wrapper that fails on Godot errors. A `Makefile` wraps `check` (headless tests) and `android` (export debug APK, `adb install`, launch).

**Tech Stack:** Godot 4.7.2 (GDScript, Compatibility renderer), OpenJDK 25 (Homebrew `openjdk@25`), Android SDK at `~/Library/Android/sdk`, GNU Make, Bash.

**Spec:** `docs/superpowers/specs/2026-12-06-hello-world-scaffold-design.md`

## Global Constraints

- Godot version: 4.7.2-stable (Homebrew cask `godot`). Export templates must be exactly `4.7.2.stable`.
- Godot's Java: OpenJDK 25 at `/opt/homebrew/opt/openjdk@25/libexec/openjdk.jdk/Contents/Home`. If Android export fails because of the JDK, fall back to JDK 17 at `/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home` and record that in `docs/setup.md`.
- Android SDK root: `/Users/mike/Library/Android/sdk` (already present: platform-tools, build-tools 35.0.0 + 36.0.0, platforms;android-36).
- Debug keystore: `~/.android/debug.keystore`, alias `androiddebugkey`, password `android` (already present). Never commit keystores or `.godot/export_credentials.cfg`.
- Orientation: sensor landscape (`display/window/handheld/orientation=4`).
- Base resolution 1280×720, stretch mode `canvas_items`, aspect `expand`.
- Renderer: Compatibility (`gl_compatibility`) for desktop and mobile.
- Android package name: `com.mikeciav.towerdefensepoc`; app name "Tower Defense POC"; arm64-v8a only; prebuilt template export (no Gradle build).
- Title text exactly `Tower Defense POC`; counter text exactly `Taps: <n>`, starting at `Taps: 0`.
- Commits: no `Co-Authored-By` lines (user's global instruction). Work on branch `hello-world-scaffold`.
- iOS and CI are out of scope; they become GitHub issues in Task 5.

## Board Tracking

Each task has a story on https://github.com/users/mikeciav/projects/1, all sub-issues of #1. Move a story to **In progress** when starting its task and **Done** when its task is complete; put `Refs #N` in that task's commits.

| Task | Story |
|---|---|
| Design + plan (complete) | #2 |
| 1. Toolchain | #3 |
| 2. Project skeleton | #4 |
| 3. Main scene | #5 |
| 4. Android deploy | #6 |
| 5. README + follow-ups | #7 |

## Review Focus

1. **One physical tap must count exactly once.** With Godot's default `emulate_mouse_from_touch`, a touch produces both `InputEventScreenTouch` and an emulated left `InputEventMouseButton`; handling both would double-count. Pinned in Task 3 (raw touch ignored, press counts once).
2. **Finger release must not count.** A tap is press + release; only the press counts. Pinned in Task 3.
3. **Taps on top of the labels must still count.** Child `Control`s that stop mouse events would swallow taps over the text. All nodes in the scene use `mouse_filter = 2` (ignore); pinned in Task 3 by a test asserting the filter on every Control.
4. **Godot exits 0 even when a script fails to parse.** `make check` must still fail. Pinned in Task 2 by deliberately breaking a test and confirming `make check` fails.
5. **Phone held either way round (landscape left/right) must keep the app upright, and the layout must fill wider-than-16:9 screens.** Pinned in Task 2 by asserting orientation=4 and stretch aspect `expand`; verified by rotating the phone in Task 4.

---

### Task 1: Install and configure the toolchain

**Files:**
- Create: `tools/setup-godot-android.sh`
- Create: `docs/setup.md`

**Interfaces:**
- Consumes: nothing.
- Produces: `godot` on PATH reporting `4.7.2.stable`; export templates in `~/Library/Application Support/Godot/export_templates/4.7.2.stable/`; Godot editor settings containing Android SDK, JDK and keystore paths. Later tasks call `godot` and `$HOME/Library/Android/sdk/platform-tools/adb`.

- [ ] **Step 1: Install Godot and JDK 25**

```bash
brew install --cask godot
brew install openjdk@25
```

- [ ] **Step 2: Verify installs**

Run: `godot --version; /opt/homebrew/opt/openjdk@25/bin/java -version`
Expected: first line starts with `4.7.2.stable`; Java prints `openjdk version "25.`
If `godot` is not on PATH, use `/Applications/Godot.app/Contents/MacOS/Godot` and set `GODOT` to that path in every later command and in the Makefile default.

- [ ] **Step 3: Install export templates**

The `.tpz` is ~1 GB.

```bash
TPL_DIR="$HOME/Library/Application Support/Godot/export_templates/4.7.2.stable"
mkdir -p "$TPL_DIR"
curl -L -o /tmp/godot-templates.tpz \
  https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz
unzip -q -o /tmp/godot-templates.tpz -d /tmp/godot-templates
mv /tmp/godot-templates/templates/* "$TPL_DIR"/
rm -rf /tmp/godot-templates /tmp/godot-templates.tpz
```

Run: `ls "$HOME/Library/Application Support/Godot/export_templates/4.7.2.stable" | grep android`
Expected: `android_debug.apk`, `android_release.apk`, `android_source.zip`.

- [ ] **Step 4: Write the editor-settings script**

`tools/setup-godot-android.sh`:

```bash
#!/usr/bin/env bash
# Points the Godot editor at the Android SDK, JDK and debug keystore.
# Safe to re-run: each key is removed before being re-added.
set -euo pipefail

GODOT="${GODOT:-godot}"
ANDROID_SDK="${ANDROID_SDK:-$HOME/Library/Android/sdk}"
JAVA_SDK="${JAVA_SDK:-/opt/homebrew/opt/openjdk@25/libexec/openjdk.jdk/Contents/Home}"
KEYSTORE="${KEYSTORE:-$HOME/.android/debug.keystore}"
SETTINGS_DIR="$HOME/Library/Application Support/Godot"

# The editor writes its settings file the first time it runs. Use a throwaway
# project so this works before (or independently of) the real one.
bootstrap="$(mktemp -d)"
trap 'rm -rf "$bootstrap"' EXIT
echo 'config_version=5' > "$bootstrap/project.godot"
"$GODOT" --headless --editor --quit --path "$bootstrap" >/dev/null 2>&1 || true

settings="$(ls -t "$SETTINGS_DIR"/editor_settings-4*.tres | head -n 1)"
echo "Updating $settings"

set_key() {
  local key="$1" value="$2"
  sed -i '' "\|^$key = |d" "$settings"
  # [resource] is the last section, so appending keeps the key inside it.
  echo "$key = $value" >> "$settings"
}

set_key "export/android/android_sdk_path" "\"$ANDROID_SDK\""
set_key "export/android/java_sdk_path" "\"$JAVA_SDK\""
set_key "export/android/debug_keystore" "\"$KEYSTORE\""
set_key "export/android/debug_keystore_user" "\"androiddebugkey\""
set_key "export/android/debug_keystore_pass" "\"android\""
```

Run it:

```bash
chmod +x tools/setup-godot-android.sh
tools/setup-godot-android.sh
```

- [ ] **Step 5: Verify editor settings**

Run: `grep '^export/android/' "$HOME/Library/Application Support/Godot/"editor_settings-4*.tres`
Expected: exactly five lines, one per key above, with the paths from the script.

- [ ] **Step 6: Write `docs/setup.md`**

```markdown
# Development Setup (macOS, Apple Silicon)

## Tools

| Tool | Install | Notes |
|---|---|---|
| Godot 4.7.2 | `brew install --cask godot` | `godot` CLI on PATH |
| OpenJDK 25 | `brew install openjdk@25` | Used by Godot for Android signing |
| Android SDK | `brew install --cask android-commandlinetools`, then `sdkmanager --sdk_root=$HOME/Library/Android/sdk "platform-tools" "build-tools;36.0.0" "platforms;android-36"` | SDK root `~/Library/Android/sdk` |
| Export templates | See below | Must match the Godot version exactly |

### Export templates

    TPL_DIR="$HOME/Library/Application Support/Godot/export_templates/4.7.2.stable"
    mkdir -p "$TPL_DIR"
    curl -L -o /tmp/godot-templates.tpz https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz
    unzip -q -o /tmp/godot-templates.tpz -d /tmp/godot-templates
    mv /tmp/godot-templates/templates/* "$TPL_DIR"/

### Point Godot at the SDK, JDK and keystore

    tools/setup-godot-android.sh

Override with `ANDROID_SDK=`, `JAVA_SDK=`, `KEYSTORE=` if your paths differ. The debug keystore is `~/.android/debug.keystore` (alias `androiddebugkey`, password `android`); create one with:

    keytool -genkeypair -v -keystore ~/.android/debug.keystore -storepass android -alias androiddebugkey -keypass android -keyalg RSA -validity 10000 -dname "CN=Android Debug,O=Android,C=US"

## Pixel setup (one time)

1. Settings → About phone → tap **Build number** 7 times.
2. Settings → System → Developer options → turn on **USB debugging**.
3. Plug the phone into the Mac and tap **Allow** on the "Allow USB debugging?" prompt.
4. `~/Library/Android/sdk/platform-tools/adb devices` should list the phone as `device`.

## Everyday commands

    make check     # headless tests
    make android   # build debug APK, install on the connected phone, launch it

Or open the project in Godot and click the Android icon in the top-right toolbar (one-click deploy).
```

- [ ] **Step 7: Commit**

```bash
git add tools/setup-godot-android.sh docs/setup.md
git commit -m "Add toolchain setup script and docs"
```

---

### Task 2: Project skeleton and headless check

**Files:**
- Create: `project.godot`
- Create: `.gitignore`
- Create: `tools/godot-headless.sh`
- Create: `Makefile`
- Create: `tests/test_project_settings.gd`

**Interfaces:**
- Consumes: `godot` from Task 1.
- Produces: `make check` (runs every `tests/test_*.gd`); `tools/godot-headless.sh <godot args>` — exits non-zero if Godot exits non-zero or prints `SCRIPT ERROR`, `Parse Error` or a line starting `ERROR:`. Test convention for Tasks 3+: a test file `extends SceneTree`, does its work in a deferred `_run()`, prints `FAIL: <msg>` per failure and calls `quit(1)` on any failure, else prints `PASS: <file>` and `quit(0)`.

- [ ] **Step 1: Write the headless wrapper**

`tools/godot-headless.sh`:

```bash
#!/usr/bin/env bash
# Runs Godot headless against this project. Fails on a non-zero exit code OR on
# error lines in the output, because Godot exits 0 even when a script fails to parse.
set -uo pipefail

GODOT="${GODOT:-godot}"
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
log="$(mktemp)"
trap 'rm -f "$log"' EXIT

"$GODOT" --headless --path "$REPO_ROOT" "$@" 2>&1 | tee "$log"
status=${PIPESTATUS[0]}

if [ "$status" -ne 0 ]; then
  echo "godot exited with status $status" >&2
  exit "$status"
fi
if grep -qE 'SCRIPT ERROR|Parse Error|^ERROR:' "$log"; then
  echo "godot reported errors (see output above)" >&2
  exit 1
fi
```

Run: `chmod +x tools/godot-headless.sh`

- [ ] **Step 2: Write the Makefile**

`Makefile` (recipe lines are indented with a TAB):

```make
GODOT ?= godot
export GODOT

TESTS := $(wildcard tests/test_*.gd)

.PHONY: check import

import:
	tools/godot-headless.sh --import

check: import
	@for t in $(TESTS); do \
		echo "== $$t"; \
		tools/godot-headless.sh --script "res://$$t" || exit 1; \
	done
```

- [ ] **Step 3: Write the failing settings test**

`tests/test_project_settings.gd`:

```gdscript
extends SceneTree

var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_expect_setting("application/config/name", "Tower Defense POC")
	_expect_setting("application/run/main_scene", "res://scenes/main.tscn")
	_expect_setting("display/window/size/viewport_width", 1280)
	_expect_setting("display/window/size/viewport_height", 720)
	_expect_setting("display/window/stretch/mode", "canvas_items")
	_expect_setting("display/window/stretch/aspect", "expand")
	_expect_setting("display/window/handheld/orientation", 4)  # sensor landscape
	_expect_setting("rendering/renderer/rendering_method", "gl_compatibility")
	_expect_setting("rendering/renderer/rendering_method.mobile", "gl_compatibility")
	_expect_setting("rendering/textures/vram_compression/import_etc2_astc", true)
	_expect_setting("input_devices/pointing/emulate_mouse_from_touch", true)
	_finish()


func _expect_setting(name: String, expected: Variant) -> void:
	var actual: Variant = ProjectSettings.get_setting(name)
	if actual != expected:
		_failed = true
		print("FAIL: %s expected %s, got %s" % [name, expected, actual])


func _finish() -> void:
	if _failed:
		quit(1)
	else:
		print("PASS: test_project_settings")
		quit(0)
```

- [ ] **Step 4: Write a minimal `project.godot` and run the test to see it fail**

```ini
config_version=5

[application]

config/name="Tower Defense POC"
```

Run: `make check`
Expected: exit non-zero with `FAIL:` lines for the viewport, stretch, orientation and renderer settings.

- [ ] **Step 5: Complete `project.godot`**

`run/main_scene` points at a scene created in Task 3; Godot only warns about that until then, and the settings test checks the string only.

```ini
config_version=5

[application]

config/name="Tower Defense POC"
run/main_scene="res://scenes/main.tscn"
config/features=PackedStringArray("4.7", "GL Compatibility")

[display]

window/size/viewport_width=1280
window/size/viewport_height=720
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"
window/handheld/orientation=4

[input_devices]

pointing/emulate_mouse_from_touch=true

[rendering]

renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
textures/vram_compression/import_etc2_astc=true
```

- [ ] **Step 6: Run the test to see it pass**

Run: `make check`
Expected: exit 0, output contains `PASS: test_project_settings`. If `--import` prints an `ERROR:` about the missing main scene, temporarily remove the `run/main_scene` line from `project.godot` and the matching assertion, and restore both in Task 3 Step 4.

- [ ] **Step 7: Prove `make check` catches parse errors (Review Focus 4)**

Run: `cp tests/test_project_settings.gd /tmp/tps.gd && echo 'func broken(' >> tests/test_project_settings.gd; make check; echo "exit=$?"; mv /tmp/tps.gd tests/test_project_settings.gd`
Expected: `exit=` followed by a non-zero number and a `Parse Error` / `SCRIPT ERROR` line. Then confirm `make check` passes again.

- [ ] **Step 8: Write `.gitignore`**

```gitignore
# Godot cache and per-machine export credentials
.godot/
# Build output
build/
*.apk
*.aab
# Gradle build template (not used yet)
android/
.DS_Store
```

- [ ] **Step 9: Commit**

Godot 4.4+ generates `*.uid` files next to scripts; commit them.

```bash
git add project.godot .gitignore Makefile tools/godot-headless.sh tests/
git commit -m "Add Godot project skeleton and headless test runner"
```

---

### Task 3: Main scene with tap counter

**Files:**
- Create: `scenes/main.tscn`
- Create: `scripts/main.gd`
- Test: `tests/test_main.gd`

**Interfaces:**
- Consumes: `make check` and the test convention from Task 2.
- Produces: scene `res://scenes/main.tscn` with root `Main` (Control, script `main.gd`), labels at `VBox/Title` and `VBox/TapCount`. `main.gd` exposes `var tap_count: int` and `func register_tap() -> void`.

- [ ] **Step 1: Write the failing test**

`tests/test_main.gd`:

```gdscript
extends SceneTree

var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var title: Label = main.get_node("VBox/Title")
	var counter: Label = main.get_node("VBox/TapCount")

	_expect(title.text == "Tower Defense POC", "title text, got '%s'" % title.text)
	_expect(counter.text == "Taps: 0", "starts at zero, got '%s'" % counter.text)

	main._unhandled_input(_click(true))
	_expect(counter.text == "Taps: 1", "press counts once, got '%s'" % counter.text)

	main._unhandled_input(_click(false))
	_expect(counter.text == "Taps: 1", "release does not count, got '%s'" % counter.text)

	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	main._unhandled_input(touch)
	_expect(counter.text == "Taps: 1", "raw touch ignored (arrives as emulated click), got '%s'" % counter.text)

	main._unhandled_input(_click(true, MOUSE_BUTTON_RIGHT))
	_expect(counter.text == "Taps: 1", "right click ignored, got '%s'" % counter.text)

	main._unhandled_input(_click(true))
	_expect(counter.text == "Taps: 2", "second press counts, got '%s'" % counter.text)

	for node in [main, main.get_node("VBox"), title, counter]:
		_expect((node as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"%s must ignore mouse so taps reach _unhandled_input" % node.name)

	_finish()


func _click(pressed: bool, button: MouseButton = MOUSE_BUTTON_LEFT) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	return event


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failed = true
		print("FAIL: " + message)


func _finish() -> void:
	if _failed:
		quit(1)
	else:
		print("PASS: test_main")
		quit(0)
```

- [ ] **Step 2: Run it to see it fail**

Run: `make check`
Expected: non-zero exit; error that `res://scenes/main.tscn` cannot be loaded.

- [ ] **Step 3: Write the scene and script**

`scripts/main.gd`:

```gdscript
extends Control

var tap_count: int = 0

@onready var _tap_label: Label = $VBox/TapCount


func _unhandled_input(event: InputEvent) -> void:
	# Phone touches arrive as emulated left clicks (emulate_mouse_from_touch),
	# so handling only mouse buttons counts each tap once on phone and desktop.
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		register_tap()


func register_tap() -> void:
	tap_count += 1
	_tap_label.text = "Taps: %d" % tap_count
```

`scenes/main.tscn`:

```
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/main.gd" id="1_main"]

[node name="Main" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
mouse_filter = 2
script = ExtResource("1_main")

[node name="VBox" type="VBoxContainer" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
mouse_filter = 2
alignment = 1

[node name="Title" type="Label" parent="VBox"]
layout_mode = 2
mouse_filter = 2
theme_override_font_sizes/font_size = 64
text = "Tower Defense POC"
horizontal_alignment = 1

[node name="TapCount" type="Label" parent="VBox"]
layout_mode = 2
mouse_filter = 2
theme_override_font_sizes/font_size = 40
text = "Taps: 0"
horizontal_alignment = 1
```

- [ ] **Step 4: Run tests to see them pass**

Run: `make check`
Expected: exit 0; output contains `PASS: test_project_settings` and `PASS: test_main`. (If Task 2 Step 6 removed `run/main_scene`, restore it and its assertion now.)

- [ ] **Step 5: Desktop smoke run**

Run: `godot --path .` and click in the window a few times (including on the text), then close it.
Expected: a 1280×720 window shows the title and the counter goes up by one per click.

- [ ] **Step 6: Commit**

```bash
git add scenes/ scripts/ tests/test_main.gd
git commit -m "Add main scene with tap counter"
```

---

### Task 4: Android export and deploy to the Pixel

**Files:**
- Create: `export_presets.cfg`
- Modify: `Makefile` (add `android` target)

**Interfaces:**
- Consumes: toolchain from Task 1; project from Tasks 2–3.
- Produces: `make android` → `build/android/tower-defense-poc.apk` installed and launched on the connected device.

- [ ] **Step 1: Write the export preset**

`export_presets.cfg`. Godot fills any option left out with its default, and rewrites the file with the full option list the first time the editor saves it; commit that rewrite.

```ini
[preset.0]

name="Android"
platform="Android"
runnable=true
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter="tests/*, tools/*, docs/*"
export_path="build/android/tower-defense-poc.apk"
script_export_mode=2

[preset.0.options]

gradle_build/use_gradle_build=false
architectures/armeabi-v7a=false
architectures/arm64-v8a=true
architectures/x86=false
architectures/x86_64=false
package/unique_name="com.mikeciav.towerdefensepoc"
package/name="Tower Defense POC"
package/signed=true
screen/immersive_mode=true
```

- [ ] **Step 2: Add the `android` target to the Makefile**

Append to `Makefile` and add `android` to `.PHONY`:

```make
ANDROID_HOME ?= $(HOME)/Library/Android/sdk
ADB ?= $(ANDROID_HOME)/platform-tools/adb
APK := build/android/tower-defense-poc.apk
PACKAGE := com.mikeciav.towerdefensepoc

android: import
	mkdir -p build/android
	tools/godot-headless.sh --export-debug "Android" $(APK)
	$(ADB) install -r $(APK)
	$(ADB) shell monkey -p $(PACKAGE) -c android.intent.category.LAUNCHER 1
```

- [ ] **Step 3: Export without a phone to validate the toolchain**

Run: `mkdir -p build/android && tools/godot-headless.sh --export-debug "Android" build/android/tower-defense-poc.apk && ls -lh build/android/`
Expected: an APK of roughly 25–40 MB.
If export fails:
- Message names a missing SDK package (build-tools, platform) → install exactly that package: `sdkmanager --sdk_root="$HOME/Library/Android/sdk" "<package from message>"`, re-run.
- Message mentions Java / `apksigner` / `keytool` / unsupported class version → JDK 25 problem: re-run `JAVA_SDK=/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home tools/setup-godot-android.sh`, re-run the export, and change the OpenJDK row and `JAVA_SDK` default in `docs/setup.md` / `tools/setup-godot-android.sh` to 17 with a one-line note on why. Tell the user.

- [ ] **Step 4: Verify the APK signature and package**

Run: `$HOME/Library/Android/sdk/build-tools/36.0.0/apksigner verify --print-certs build/android/tower-defense-poc.apk | head -3`
Expected: `Signer #1 certificate DN: C=US, O=Android, CN=Android Debug` (matches `~/.android/debug.keystore`).

- [ ] **Step 5: Phone setup (USER ACTION)**

Ask the user to follow "Pixel setup" in `docs/setup.md`, then run: `~/Library/Android/sdk/platform-tools/adb devices`
Expected: one line ending in `device` (not `unauthorized` — if so, re-accept the prompt on the phone).

- [ ] **Step 6: Deploy**

Run: `make android`
Expected: `Success` from `adb install`, then the app opens on the phone.

- [ ] **Step 7: On-device acceptance (USER CONFIRMS)**

Ask the user to confirm on the Pixel:
- App icon "Tower Defense POC" is in the app drawer.
- Screen is landscape, full screen, shows "Tower Defense POC" and "Taps: 0".
- Each tap anywhere (including on the text) adds exactly 1.
- Rotating the phone 180° flips the app to stay upright.

- [ ] **Step 8: Commit**

Open the project once in the editor (`godot --path . --editor`, then close) so Godot normalizes `export_presets.cfg`; confirm `git status` shows no `export_credentials.cfg` (it lives under the ignored `.godot/`).

```bash
git add export_presets.cfg Makefile project.godot
git commit -m "Add Android export preset and make android deploy target"
```

---

### Task 5: README, follow-up issues, push

**Files:**
- Modify: `README.md`

**Interfaces:**
- Consumes: everything above.
- Produces: README pointing at setup; two issues on the GitHub project board.

- [ ] **Step 1: Update README.md**

```markdown
# tower-defense-poc

A tower defense game for Android (and later iOS), built with Godot 4 and GDScript.

## Quick start

1. Set up tools and your phone: [docs/setup.md](docs/setup.md)
2. `make check` — run headless tests
3. `make android` — build, install and launch on a USB-connected Android phone

Or open the folder in Godot 4.7 and press F5 to run on desktop.
```

- [ ] **Step 2: Commit and push**

```bash
git add README.md
git commit -m "Document quick start in README"
git push
```

- [ ] **Step 3: File follow-up issues and add them to the project board**

Adding to a Projects (v2) board needs the `project` scope. If `gh auth status` does not list it, ask the user to run `! gh auth refresh -s project`.

```bash
ios=$(gh issue create --repo mikeciav/tower-defense-poc --title "Add iOS export" --body "Install full Xcode, add an iOS export preset in Godot, and run the app on an iPhone. Signing: free Apple ID (7-day re-sign) or paid developer account. No changes to existing scenes/scripts expected. See docs/superpowers/specs/2026-12-06-hello-world-scaffold-design.md (Deferred).")
ci=$(gh issue create --repo mikeciav/tower-defense-poc --title "CI: build debug APK on push" --body "GitHub Actions workflow that installs Godot 4.7.2 + export templates, runs make check, and exports a debug APK as a build artifact. See docs/superpowers/specs/2026-12-06-hello-world-scaffold-design.md (Deferred).")
gh project item-add 1 --owner mikeciav --url "$ios"
gh project item-add 1 --owner mikeciav --url "$ci"
```

Expected: both issue URLs printed; both appear on https://github.com/users/mikeciav/projects/1/views/1.
