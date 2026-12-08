GODOT ?= godot
export GODOT

TESTS := $(wildcard tests/test_*.gd)

.PHONY: check import android

import:
	tools/godot-headless.sh --import

check: import
	@for t in $(TESTS); do \
		echo "== $$t"; \
		tools/godot-headless.sh --script "res://$$t" || exit 1; \
	done

ANDROID_HOME ?= $(HOME)/Library/Android/sdk
ADB ?= $(ANDROID_HOME)/platform-tools/adb
APK := build/android/tower-defense-poc.apk
PACKAGE := com.mikeciav.towerdefensepoc
# Android user to install for. 0 is the phone's personal profile; plain `adb install`
# also installs into any Work profile, so the user is always passed explicitly.
ANDROID_USER ?= 0

android: import
	mkdir -p build/android
	GODOT_TIMEOUT=300 tools/godot-headless.sh --export-debug "Android" $(APK)
	$(ADB) install --user $(ANDROID_USER) -r $(APK)
	$(ADB) shell am start --user $(ANDROID_USER) -n \
		"$$($(ADB) shell cmd package resolve-activity --brief --user $(ANDROID_USER) $(PACKAGE) | tail -1)"
