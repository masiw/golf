#!/usr/bin/env bash
# Moves an issue to a status column on the project board (https://github.com/users/masiw/projects/6).
# Usage: tools/issue_status.sh <issue-number> <status>     e.g. tools/issue_status.sh 61 "In progress"
# Adds the issue to the board first if it is not on it yet.
# Needs the GitHub CLI with the "project" scope: gh auth refresh -h github.com -s project
set -euo pipefail
cd "$(dirname "$0")/.."

OWNER=masiw
PROJECT=6

if [ $# -ne 2 ]; then
	echo "usage: $0 <issue-number> <status>" >&2
	exit 2
fi
issue=$1
status=$2

# gh on Windows may end lines with CR; strip it so the values compare and pass cleanly.
field() { gh project field-list "$PROJECT" --owner "$OWNER" --format json --jq "$1" | tr -d '\r'; }

field_id=$(field '.fields[] | select(.name == "Status") | .id')
option_id=$(field '.fields[] | select(.name == "Status") | .options[] | "\(.name)\t\(.id)"' \
	| awk -F '\t' -v want="$status" '$1 == want { print $2 }')
if [ -z "$option_id" ]; then
	echo "unknown status \"$status\". The board's columns are:" >&2
	field '.fields[] | select(.name == "Status") | .options[].name' | sed 's/^/  /' >&2
	exit 2
fi

url=$(gh issue view "$issue" --json url --jq .url | tr -d '\r')
project_id=$(gh project view "$PROJECT" --owner "$OWNER" --format json --jq .id | tr -d '\r')
# item-add returns the existing item when the issue is already on the board.
item_id=$(gh project item-add "$PROJECT" --owner "$OWNER" --url "$url" --format json --jq .id | tr -d '\r')

gh project item-edit --project-id "$project_id" --id "$item_id" --field-id "$field_id" \
	--single-select-option-id "$option_id" > /dev/null
echo "#$issue → $status"
