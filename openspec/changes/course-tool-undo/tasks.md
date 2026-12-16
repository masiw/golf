# Tasks

## 1. Undo history in the panel

- [x] 1.1 In `addons/course_tool/hole_panel.gd`, add `undo_redo: Object`, defaulting to a core `UndoRedo` the panel creates for itself, and one function per call that differs between the two kinds of history (see design.md): starting an action (for the editor's manager `create_action(name, UndoRedo.MERGE_DISABLE, self, false, false)` then `force_fixed_history()`, for a core `UndoRedo` `create_action(name)`), and adding the do and undo calls that mark a hole unsaved (for the editor's manager `add_do_method(self, method, hole)`, for a core `UndoRedo` `add_do_method(callable.bind(hole))`, and the same for undo). The step marks its own hole, not the one shown. Verify with the tests of 1.3
- [x] 1.2 Turn each resize and par choice that changes the hole into one action: `rows` or `par` as do and undo property, the mark method as do and undo method, applied by `commit_action()`, with names such as "Add row at top" and "Set par to 5". Edits that change nothing add no action. Verify with the tests of 1.3
- [x] 1.3 Extend `tests/test_course_tool_panel.gd`, undoing and redoing through the panel's own `UndoRedo`: "Undoing a resize", "Undoing par" (par shown goes back too), "Edit that changes nothing" (resize at a limit, the hole's own par: no step), "Undoing a hole that is not shown", and "Undo and redo mark the hole unsaved" (edit, save to a `user://` path, undo: unsaved; save, redo: unsaved). Check that the existing panel tests still pass. Verify with `tools/run_tests.sh course_tool_panel`

## 2. One step per stroke

- [x] 2.1 In `addons/course_tool/hole_view.gd`, remember the rows at the press and, when the stroke ends, emit one signal with the hole and the rows before and after, only when they differ. A stroke ends on release, on motion without the button, when the view is given another hole, and when it leaves the tree (see design.md). Painting while the button is held stays as it is, including the `edited` signal on every change, which the panel keeps using to mark the hole unsaved at once. Verify with the tests of 2.3
- [x] 2.2 In the panel, record that signal as a "Paint tiles" action with `rows` as do and undo property and the mark method, committed with `commit_action(false)`, and mark the hole unsaved directly. Verify with the tests of 2.3
- [x] 2.3 Add tests: in `tests/test_course_tool_view.gd`, the stroke signal fires once per stroke with the right rows for a release, a motion without the button and a change of hole, and not for a stroke that changed nothing; in `tests/test_course_tool_panel.gd`, "Undoing a stroke", "Redoing a stroke", "Several edits undo in reverse order" painting a cell with its own type adding no step, and "Unfinished stroke counts as unsaved" (a saved hole is unsaved and in `unsaved_status()` after a press and a motion, before the release). Verify with `tools/run_tests.sh course_tool`

## 3. The editor's history

- [x] 3.1 In `addons/course_tool/plugin.gd`, give the panel `get_undo_redo()` in `_enter_tree`, after creating it. No file access there. Verify with `tools/run_tests.sh` (the import loads the plugin without errors)

## 4. Documentation

- [x] 4.1 Update `README.md`'s Course tool line (edits can be undone and redone with the editor's undo and redo) and the `addons/course_tool/` row of `AGENTS.md`'s layout table (`plugin.gd` hands the editor's undo history to the panel; `hole_panel.gd` records each edit as an undo step). Confirm `todo.md` stays unticked (#27 to #29 are open) and `docs/` needs no change (only `docs/vision.md`, never edited), and say so in the PR description

## 5. Final check

- [x] 5.1 Run `openspec validate --all --strict` and `tools/run_tests.sh`, and verify both pass
- [ ] 5.2 Manual check in the editor ("Undo and redo in the editor", "Saving with the editor", "Closing after saving in the course tool", "Editing after undoing past the editor's save"), on a copy of a hole: paint a fast stroke, add a row, set par, then Ctrl+Z three times and Ctrl+Shift+Z three times, with a scene open and with none; each is one step, the tab follows, the Output panel shows "Global Undo: ..." and no errors. Do the same on a new HoleData made in the inspector and not saved (no "history mismatch" error). Save with the tab's Save and close the editor: it does not ask. Edit again and close: it asks with the tool's message. Then "Editing after undoing past the editor's save": paint, Ctrl+S, Ctrl+Z, paint again, the tab's Save, close: the editor asks its own question, and saving there closes it with the hole's file as painted. Restore the hole afterwards
- [ ] 5.3 Manual check that the game is unchanged: play the first hole once

## Workflow follow-up

- Archive the change once the user says the review is done (`/openspec-archive-change`).
