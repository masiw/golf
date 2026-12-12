#!/usr/bin/env bash
# Runs the headless test suite. Usage: tools/run_tests.sh [filter]
# Uses $GODOT if set, otherwise `godot` on PATH.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"

# A fresh clone has no .godot/ cache, so class_name types aren't registered yet.
if [ ! -f .godot/global_script_class_cache.cfg ]; then
	echo "No .godot/ cache yet, importing the project first..." >&2
	"$GODOT" --headless --path . --import
	if [ ! -f .godot/global_script_class_cache.cfg ]; then
		echo "Import did not create the class cache; see the output above." >&2
		exit 1
	fi
fi

# --fixed-fps: each frame is 1/60 s of game time without waiting for real time, so tests that wait for
# tweens run fast and the same every time.
exec "$GODOT" --headless --path . --fixed-fps 60 -s res://tests/run_tests.gd -- "$@"
