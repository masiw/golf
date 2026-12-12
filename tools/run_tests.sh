#!/usr/bin/env bash
# Runs the headless test suite. Usage: tools/run_tests.sh [filter]
# Uses $GODOT if set, otherwise `godot` on PATH.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"

# A fresh clone has no .godot/ cache, so class_name types aren't registered yet.
if [ ! -f .godot/global_script_class_cache.cfg ]; then
	"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
fi

exec "$GODOT" --headless --path . -s res://tests/run_tests.gd -- "$@"
