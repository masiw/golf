#!/usr/bin/env bash
# Runs the headless test suite. Usage: tools/run_tests.sh [filter]
# Uses $GODOT if set, otherwise `godot` on PATH.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"

# Godot's import registers class_name types and creates .gd.uid files and imported assets. The tests use what
# the last import left in .godot/, so a class added since then is unknown to them.
IMPORT_STATE_FILE=.godot/run_tests_import_state.txt

# A line that (partly) declares a class: annotations and class_name/extends at the top, and inner classes,
# which a class_name script can extend (`extends "res://base.gd".Inner`).
DECLARATION='^[[:space:]]*(@tool|@abstract|@icon|class_name|extends|class[[:space:]])'

# Sets IMPORT_SOURCES to what an import depends on:
# - which files exist. Like Godot, the glob skips hidden files, but it adds the .gdignore markers that hide a
#   folder from Godot.
# - each script's declaration lines, with the lines they continue onto: after a trailing backslash, or until
#   their brackets close, as in a multi-line `@icon(...)` followed by `class_name` on its closing line.
# Script bodies, scenes and resources are read fresh on every run, so editing them needs no import.
# Sets IMPORT_STATE to that plus what the import produced: .uid and .import files, and the class cache, which
# the editor or a manual import may have rewritten since (e.g. on another branch).
# Built-ins only: starting a process costs a lot in Git Bash.
# Bash older than 4 has no globstar; there it returns 1 and the caller imports every time.
import_state() {
	shopt -s globstar nullglob 2>/dev/null || return 1
	local file line opens closes depth continued generated="" cache=""
	IMPORT_SOURCES=""
	for file in ** **/.gdignore; do
		[ -f "$file" ] || continue
		case "$file" in
			*.uid | *.import) generated+="$file"$'\n'; continue ;;
		esac
		IMPORT_SOURCES+="$file"$'\n'
		[[ "$file" == *.gd ]] || continue
		continued=false
		depth=0
		while IFS= read -r line || [ -n "$line" ]; do
			line="${line#$'\xEF\xBB\xBF'}" # byte-order mark, which Godot skips
			line="${line%$'\r'}"
			if $continued || [[ "$line" =~ $DECLARATION ]]; then
				IMPORT_SOURCES+="$file: $line"$'\n'
				opens="${line//[^(\[]/}"
				closes="${line//[^)\]]/}"
				depth=$((depth + ${#opens} - ${#closes}))
				if [[ "$line" == *\\ ]] || ((depth > 0)); then continued=true; else continued=false; depth=0; fi
			fi
		done < "$file"
	done
	IFS= read -r -d '' cache < .godot/global_script_class_cache.cfg || true
	IMPORT_STATE="$IMPORT_SOURCES$generated$cache"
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
	sources_before=""
	if import_state; then sources_before="$IMPORT_SOURCES"; fi
	"$GODOT" --headless --path . --import
	if [ ! -f .godot/global_script_class_cache.cfg ]; then
		echo "Import did not create the class cache; see the output above." >&2
		exit 1
	fi
	# Taken after the import, which adds .uid and .import files and the cache. If a source changed while Godot
	# was importing, the import may have missed it: leave the snapshot empty so the next run imports again.
	if import_state; then
		if [ "$IMPORT_SOURCES" == "$sources_before" ]; then
			printf '%s' "$IMPORT_STATE" > "$IMPORT_STATE_FILE"
		else
			: > "$IMPORT_STATE_FILE"
			echo "Files changed during the import; the next run imports again." >&2
		fi
	fi
fi

# --fixed-fps: each frame is 1/60 s of game time without waiting for real time, so tests that wait for
# tweens run fast and the same every time.
exec "$GODOT" --headless --path . --fixed-fps 60 -s res://tests/run_tests.gd -- "$@"
