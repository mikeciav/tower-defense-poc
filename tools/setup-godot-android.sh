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
# One-click deploy otherwise runs a plain `adb install`, which also installs into
# a Work profile. This makes it install and launch for the personal user (0) only.
set_key "export/android/force_system_user" "true"
