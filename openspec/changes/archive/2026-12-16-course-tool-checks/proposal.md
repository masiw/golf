Issue: #27

# Proposal

## Why

The Course tab shows a broken hole but does not say what is wrong with it (the spec says that is a later change). The
developer finds out only when the course tests fail, after saving and running them. The hole-format checks already
exist and are shared with the tool for this purpose; showing them while editing closes the loop, as the vision asks
("shows the hole-format checks live").

## What Changes

- The Course tab shows a list of the hole-format problems of the hole it shows: every problem the course check would
  report for that hole, in the same words, and nothing else.
- The list follows the hole: it is updated at once after every edit made in the tab (also during a paint stroke), after
  undo and redo, and when the hole changes elsewhere in the editor.
- A hole with no problems shows a line saying it passes the checks, so an empty list is never mistaken for "not checked".
- Saving still works for a broken hole. A hole being built is broken most of the time, and the course tests keep a
  broken hole off `main`.
- The requirement "Broken holes can be shown" no longer says the tool does not report what is wrong.

## Out of scope

- New hole-format rules. The tool checks exactly what the course tests check. There is no rule on the hole's size.
- Checks that a hole can be completed in play, such as a cup walled in by trees or water wider than the longest shot.
  Only checks that are deterministic and easy to verify belong here; playtesting and the AI player (#62) find the rest.
- Marking problem cells on the grid. The list names positions where the check gives them.
- Course-level checks (a course has a hole, a course is in the list); they belong to managing courses (#28).
- Refusing to save, or asking before saving, a broken hole.
- Any change to the game or to the hole file format.

## Fit with the vision

`docs/vision.md` describes the course design tool as one that "shows the hole-format checks live (at least one tee, one
cup)". This change does that and no more. The tool stays a developer tool and is never exported. No conflict.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `course-tool`: a new requirement for showing the hole's hole-format problems live. "Broken holes can be shown" drops
  the sentence that defers reporting to a later change.

## Impact

- `addons/course_tool/hole_panel.gd`: a "Checks" section in the sidebar, between Par and Save, filled from the shared
  hole checks whenever the panel refreshes.
- `scripts/hole_check.gd` is used as it is; no change to it or to `hole-format`.
- Tests: `tests/test_course_tool_panel.gd` gets tests for the list.
- Documentation: `README.md` (the Course tool line: the tab shows the hole's problems) and `AGENTS.md` (the
  `addons/course_tool/` layout row: the panel shows the hole checks). `todo.md` stays as it is: the Course tool line
  stays open while #28 and #29 are open. `docs/` holds only the vision, which is not changed.
