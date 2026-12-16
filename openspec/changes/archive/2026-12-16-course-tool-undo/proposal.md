Issue: #83

# Proposal

## Why

The Course tab paints tiles, resizes the grid and sets par (#26), but a slip cannot be taken back: a stroke across the
wrong cells, or a removed row, has to be repaired by hand or thrown away by reloading the file. Every other edit in the
Godot editor undoes with Ctrl+Z, so the tool should too. A design tool that makes trying things cheap is what the
vision asks for ("Making a new course should not need hand-editing text files").

## What Changes

- Painting, adding or removing a row or column, and choosing par in the Course tab become steps in the editor's
  undo history. Ctrl+Z undoes them and Ctrl+Shift+Z redoes them, like any other edit in the editor.
- One step per change: a whole paint stroke (press, drag, release) is one step, as is each resize and each par choice.
  An edit that changes nothing (painting a cell with the type it has, choosing the current par) adds no step.
- The steps go into the editor's global history for every hole, also for a hole that is not a file of its own, so
  undoing does not depend on which scene is open.
- Undoing and redoing count as edits: they mark the hole unsaved, even when undoing brings it back to how it was saved.
  Only saving clears the mark.
- The course tool keeps tracking unsaved holes itself. Its steps do not mark the editor's history as unsaved, so saving
  with the tool's Save button is enough, and closing the editor asks with the tool's own message, as today.

## Out of scope

- An undo or redo button in the Course tab, or an undo history panel of its own. The editor's Edit menu and shortcuts
  are the only way in.
- Clearing the unsaved mark when undoing back to the saved state.
- Undoing a save, or undoing changes made outside the Course tab (the inspector already has its own undo steps).
- Live hole-format checks (#27), creating holes and courses (#28), test-play (#29).
- Any change to the game or to the hole file format.

## Fit with the vision

`docs/vision.md` describes the course design tool as a developer tool for painting tiles, setting par and saving
holes, so that new courses need no hand-edited text. Undo makes that tool safer to use and adds nothing beyond it. The
tool stays a developer tool and is never exported. No conflict.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `course-tool`: a new requirement for undoing and redoing edits made in the Course tab. "Saving holes" says that undo
  and redo also mark the hole unsaved.

## Impact

- `addons/course_tool/`: `hole_panel.gd` records each edit as one undo step (stroke, resize, par) and takes the undo
  history it writes to from outside; `hole_view.gd` also reports a finished stroke with the rows before and after it,
  while it still reports every painted change at once, so a stroke in progress already marks the hole unsaved;
  `plugin.gd` hands the editor's undo history to the panel.
- Tests: the panel and view suites get tests for undo and redo through a plain undo history, since the test run has no
  editor.
- No change to `scripts/`, hole files or the game.
- Documentation: `README.md` (the Course tool line: edits can be undone and redone) and `AGENTS.md` (the
  `addons/course_tool/` layout row: the panel records undo steps). `todo.md` stays as it is: the Course tool line stays
  open while #27 to #29 are open. `docs/` holds only the vision, which is not changed.
