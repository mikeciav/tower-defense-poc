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

`make android` installs only for Android user 0, the phone's personal profile. Plain `adb install` would also put the app in a Work profile, so always pass `--user` when using adb directly.

Or open the project in Godot and click the Android icon in the top-right toolbar (one-click deploy).

One-click deploy only stays out of a Work profile because `tools/setup-godot-android.sh` turns on Godot's `export/android/force_system_user` editor setting. Run that script before using the button.

## Branch protection on `main`

A repository ruleset, "Protect main" (Settings → Rules → Rulesets), enforces:

- Changes reach `main` only through a pull request with 1 approving review.
- Approvals are dismissed when new commits are pushed.
- Force pushes and deleting `main` are blocked.
- The Repository admin role can bypass the rules for pull requests only. The admin can merge a PR without an approval by ticking "Merge without waiting for requirements to be met", but cannot push directly to `main`.

Claude works through `gh` as the repo admin, so every PR has the admin as its author. GitHub never counts an author's approval of their own PR, so in practice every merge uses the admin bypass. GitHub cannot stop Claude from using it either: **Claude never merges PRs, pushes to `main` or uses the bypass**. Only the owner merges.
