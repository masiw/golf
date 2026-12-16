# Tasks

## 1. Hole and course data in the editor

- [x] 1.1 Add `@tool` to `scripts/hole_data.gd` and `scripts/course_data.gd` (not `course_list.gd`; see design.md). Verify with `tools/run_tests.sh` that the game's tests still pass
- [x] 1.2 Give `hole_name`, `par` and `rows` in `scripts/hole_data.gd` setters that call `emit_changed()`. Add a test in `tests/test_hole_data.gd` that setting each of them emits `changed` once, and verify it passes with `tools/run_tests.sh hole_data`

## 2. Keep the tool out of every export

- [x] 2.1 Add `tests/test_export_presets.gd`: read `export_presets.cfg` with `ConfigFile`, fail if it has no `preset.N` section, and fail naming each preset whose `exclude_filter` lacks `addons/course_tool/*` (scenario "Export presets leave the tool out"). Verify it fails on the current file and names the Android preset
- [x] 2.2 Add `addons/course_tool/*` to the Android preset's `exclude_filter` in `export_presets.cfg`, changing nothing else in the file. Verify the test from 2.1 passes with `tools/run_tests.sh export_presets`

## 3. The hole view

- [x] 3.1 Create `addons/course_tool/hole_view.gd` (`@tool`, extends `Control`): a `hole` property, accessors for the shown name, the shown size, whether a cell has a tile and a cell's colour, and drawing in `_draw()` with whole-pixel cells fitted to the control (see design.md). The size is the widest row by the number of rows; each row shows its own characters; a character not in `TileKind.CHAR_TO_TYPE` gets the "unknown" colour. Verify the `.gd.uid` file is created by the next `tools/run_tests.sh` run
- [x] 3.2 Add `tests/test_course_tool_view.gd` for scenario "Showing a hole": with a small valid hole, the view shows its name and size, and every cell's colour is `TileKind.COLORS` of that tile's type. Verify it passes with `tools/run_tests.sh course_tool`
- [x] 3.3 Connect the view to the shown hole's `changed` signal, redraw on change, and disconnect from the previous hole when another is shown. Add tests for scenario "Hole changed while shown": after changing the shown hole's name and rows, the view shows the new name, size and cell colours; after showing a second hole, changing the first one no longer changes the view. Verify with `tools/run_tests.sh course_tool`
- [x] 3.4 Add tests for scenarios "Rows of different widths", "Unknown character" and "No rows": the shown width is the widest row and cells past a short row have no tile; the unknown colour is not any value in `TileKind.COLORS`; a hole with no rows shows its name and a size of 0 by 0 with no cells; no error is logged in any of them (the runner fails a test that logs one). Verify with `tools/run_tests.sh course_tool`

## 4. The plugin

- [ ] 4.1 Create `addons/course_tool/plugin.cfg` and `addons/course_tool/plugin.gd` (`@tool`, extends `EditorPlugin`): `_has_main_screen` true, plugin name "Course", an editor icon, `_enter_tree` that only creates the view and adds it as a child of `EditorInterface.get_editor_main_screen()`, `_exit_tree` that removes it from there with `queue_free()` and clears the reference (the view disconnects from its hole when it leaves the tree; see design.md), `_make_visible`, `_handles` that accepts a `HoleData`, and `_edit` that shows the hole and ignores `null`. Verify it loads without errors with `"$GODOT" --headless --path . --import`
- [ ] 4.2 Enable the plugin in the editor (Project Settings > Plugins) so that Godot writes the `[editor_plugins]` section to `project.godot`. Check that the diff of `project.godot` adds only that section. Verify `"$GODOT" --headless --path . --import` and `tools/run_tests.sh` still pass with the plugin enabled
- [ ] 4.3 Manual check in the editor (scenarios "Opening the project", "Selecting a hole file in the editor", "Selecting something that is not a hole" and "Hole changed in the editor"): the Course tab appears next to 2D, 3D and Script; selecting `holes/hole_01.tres` and a 22-tall hole shows each with the right name, size and tiles, filling the tab's height; selecting `main.tscn`, a course file and a script keeps the last hole shown; for scenario "Hole changed in the editor", changing the shown hole's name in the inspector updates the tab, and so does changing one of its rows in a text editor outside Godot, once the editor has reloaded the file (revert that edit afterwards). disabling the plugin in Project Settings > Plugins removes the tab without errors in the Output panel, and enabling it again brings the tab back. Note in the PR whether selecting a hole brings the tab to the front on its own

## 5. Documentation

- [ ] 5.1 Update `AGENTS.md`: add `addons/course_tool/` to the layout table; in "Gotchas", say that enabled editor plugins also run during headless import and export, so the course tool's `_enter_tree` only builds UI, and that every export preset must exclude `addons/course_tool/*` (checked by `tests/test_export_presets.gd`), including the web preset when it is added; mention in "Hole files" that the Course tab shows a selected hole. Verify the layout table lists every new file or folder
- [ ] 5.2 Update `README.md`, "Development": one line saying that the Course tab in the editor shows a hole when its file is selected, and that the tool never ships. Confirm that `todo.md` stays unticked (#26 to #29 are open) and that `docs/` (not `docs/vision.md`) needs no change, and say so in the PR description

## 6. Final check

- [ ] 6.1 Run `openspec validate --all --strict` and `tools/run_tests.sh`, and verify both pass
- [ ] 6.2 Manual check in the game: run the game from the editor with the plugin enabled and play one hole, to confirm the `@tool` scripts and change signals don't change how it plays

## Workflow follow-up

- Archive the change once the user says the review is done (`/openspec-archive-change`).
- #29 decides how test-play passes the hole to the game; the spike found that `editor/run/main_run_args` doesn't work for it.
