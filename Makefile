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

android: import
	mkdir -p build/android
	GODOT_TIMEOUT=300 tools/godot-headless.sh --export-debug "Android" $(APK)
	$(ADB) install -r $(APK)
	$(ADB) shell monkey -p $(PACKAGE) -c android.intent.category.LAUNCHER 1
