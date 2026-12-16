# Tasks

## 1. Editing rules

- [x] 1.1 Create `addons/course_tool/hole_edit.gd` (`@tool`, `extends RefCounted`, static functions only, no `class_name`; see design.md): `FILL`, `MAX_SIZE`, `paint`, `line` (Bresenham, both ends included), `add_row`, `remove_row`, `add_column`, `remove_column`. Each returns new rows and leaves its input unchanged; column changes pad short rows with `FILL` first; limits and cells without a tile return the rows unchanged; adding to a hole with no rows gives one `FILL` tile. Verify the `.gd.uid` file is created by the next `tools/run_tests.sh` run
- [x] 1.2 Add `tests/test_course_tool_edit.gd` covering the scenarios of "Resizing the grid" (top/bottom rows, left/right columns, ragged rows, smallest and largest size, no rows) and the rules behind "Painting tiles" (one cell, unknown character, same type gives equal rows, cell past a short row or outside the grid unchanged, `line` in all eight directions and for a single cell). Verify with `tools/run_tests.sh course_tool_edit`

## 2. Painting in the view

- [x] 2.1 In `addons/course_tool/hole_view.gd`, move the grid layout out of `_draw()` into one function, add `cell_at(position) -> Vector2i` and a way for tests to get a cell's centre, and check with `tools/run_tests.sh course_tool_view` that the existing view tests still pass
- [x] 2.2 Add `paint_type`, the `edited` signal and stroke handling in `_gui_input` (press, motion with the left button held, release), painting `HoleEdit.line` from the last cell with one `rows` assignment per event and only when the rows change. Verify with the tests of 2.3
- [x] 2.3 Extend `tests/test_course_tool_view.gd` with the "Painting tiles" scenarios through input events: one cell, a stroke across several cells in one motion event, motion without a press, a press outside the grid and past a short row (no change, no error), painting over an unknown character, and the same type (no `rows` change, no `edited`). Verify with `tools/run_tests.sh course_tool_view`

## 3. The panel: palette, resize, par, save

- [x] 3.1 Create `addons/course_tool/hole_panel.gd` (`@tool`, `VBoxContainer`, built in code): palette buttons for every `TileKind.Type` in a `ButtonGroup` setting the view's `paint_type`; add/remove buttons for top, bottom, left and right, disabled at the size limits; par buttons 3/4/5 plus the shown par number; a Save button disabled for a hole that cannot be saved; the `HoleView` below, whose title shows an unsaved marker. Its `hole` property passes the hole to the view and refreshes the controls. Verify the `.gd.uid` file is created by the next `tools/run_tests.sh` run
- [x] 3.2 Add unsaved tracking and saving to the panel: `is_unsaved`, `can_save`, `save`, `save_all`; every edit from the view, the resize buttons or par marks the hole. Verify with the tests of 3.4
- [x] 3.3 Wire `addons/course_tool/plugin.gd`: add the panel to the main screen instead of the view, set `panel.hole` in `_edit`, and add `_save_external_data()` and `_get_unsaved_status()` (see design.md). Keep `_enter_tree` free of file access. Verify with `tools/run_tests.sh` (the import loads the plugin without errors)
- [x] 3.4 Add `tests/test_course_tool_panel.gd`: every tile type in the palette with one selected; the resize buttons change the hole and are disabled at the limits; "Choosing par" and "Par outside the range"; "Edits mark the hole unsaved"; "Unsaved mark stays with its hole"; "Hole without a file of its own"; "Saving a hole" with a hole that took over a `user://` path, read back with `ResourceLoader.CACHE_MODE_IGNORE` and deleted after the test. Verify with `tools/run_tests.sh course_tool`

## 4. Documentation

- [x] 4.1 Update `README.md`'s Course tool line (it paints tiles, resizes the grid, sets par and saves the hole file), `AGENTS.md` (the `addons/course_tool/` layout row: `plugin.gd` also saves, plus `hole_panel.gd` and `hole_edit.gd`; "read-only for now" in "Hole files"; the `tests/` row if it lists suites), and the Purpose of `openspec/specs/course-tool/spec.md` (it shows and edits holes; courses come later). Confirm `todo.md` stays unticked (#27 to #29 are open) and `docs/` needs no change (only `docs/vision.md`, never edited), and say so in the PR description

## 5. Final check

- [x] 5.1 Run `openspec validate --all --strict` and `tools/run_tests.sh`, and verify both pass
- [x] 5.2 Manual check in the editor ("Painting by hand", "Saving with the editor"): on a copy of a hole, click and fast-drag paint with several types, add and remove rows and columns on every side, set par, save with the button and check the file's diff (same format, uid kept); edit again and press Ctrl+S, then edit again and close the editor (it asks, and saving writes the file). No errors in the Output panel. Then make the hole's file read-only and save with the button: the tab shows the file and the reason under Save, the Output panel shows the error, and the hole stays unsaved; edit a second, writable hole too and press Ctrl+S: the second is saved and the message about the first stays; make it writable again. Note in the PR whether Ctrl+S saves holes with no scene open. Restore the hole afterwards
- [x] 5.3 Manual check that the game is unchanged: play the first hole once

## Workflow follow-up

- Archive the change once the user says the review is done (`/openspec-archive-change`).
- #27 (live checks) and #83 (undo/redo) build on this change.
