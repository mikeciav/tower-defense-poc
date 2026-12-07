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
