#!/usr/bin/env bash
# Runs the headless test suite. Usage: tools/run_tests.sh [filter]
# Uses $GODOT if set, otherwise `godot` on PATH.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"

# Godot's import registers class_name types and creates .gd.uid files and imported assets. The tests use what
# the last import left in .godot/, so a class added since then is unknown to them.
IMPORT_STATE_FILE=.godot/run_tests_import_state.txt

# Sets IMPORT_STATE to what an import depends on and what it produced:
# - which files exist. Like Godot, the glob skips hidden files, but it adds the .gdignore markers that hide a
#   folder from Godot.
# - the lines that declare each script's class, with their backslash continuation lines.
# - the class cache itself, which the editor or a manual import may have rewritten since (e.g. on another branch).
# Script bodies, scenes and resources are read fresh on every run, so editing them needs no import.
# Built-ins only: starting a process costs a lot in Git Bash.
# Bash older than 4 has no globstar; there it returns 1 and the caller imports every time.
import_state() {
	shopt -s globstar nullglob 2>/dev/null || return 1
	local file line continued cache=""
	IMPORT_STATE=""
	for file in ** **/.gdignore; do
		[ -f "$file" ] || continue
		IMPORT_STATE+="$file"$'\n'
		[[ "$file" == *.gd ]] || continue
		continued=false
		while IFS= read -r line || [ -n "$line" ]; do
			line="${line#$'\xEF\xBB\xBF'}" # byte-order mark, which Godot skips
			line="${line%$'\r'}"
			if $continued || [[ "$line" =~ ^(@tool|@abstract|@icon|class_name|extends) ]]; then
				IMPORT_STATE+="$file: $line"$'\n'
				if [[ "$line" == *\\ ]]; then continued=true; else continued=false; fi
			fi
		done < "$file"
	done
	IFS= read -r -d '' cache < .godot/global_script_class_cache.cfg || true
	IMPORT_STATE+="$cache"
}

import_is_current() {
	[ -f .godot/global_script_class_cache.cfg ] && [ -f "$IMPORT_STATE_FILE" ] || return 1
	import_state || return 1
	local saved=""
	IFS= read -r -d '' saved < "$IMPORT_STATE_FILE" || true
	[ "$saved" == "$IMPORT_STATE" ]
}

if ! import_is_current; then
	echo "Project files or class declarations changed since the last import, importing first..." >&2
	"$GODOT" --headless --path . --import
	if [ ! -f .godot/global_script_class_cache.cfg ]; then
		echo "Import did not create the class cache; see the output above." >&2
		exit 1
	fi
	# Taken after the import, which adds .uid and .import files of its own.
	if import_state; then
		printf '%s' "$IMPORT_STATE" > "$IMPORT_STATE_FILE"
	fi
fi

# --fixed-fps: each frame is 1/60 s of game time without waiting for real time, so tests that wait for
# tweens run fast and the same every time.
exec "$GODOT" --headless --path . --fixed-fps 60 -s res://tests/run_tests.gd -- "$@"
