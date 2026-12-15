# Design

## Context

See proposal.md for why. A spike on #25 (Godot 4.7.2, results in the issue's comments) settled what the editor
allows:

- A hole loaded in the editor is a placeholder while `hole_data.gd` isn't `@tool`. Its properties can be read, but
  `width()`, `get_tile()` and `find_tile()` fail, and `HoleCheck.problems()` then logs an error and returns no problems.
  With `@tool` on `hole_data.gd`, all of it works. Static scripts (`HoleCheck`, `TileKind`) work in the editor
  without `@tool`.
- `ResourceSaver.save()` writes a hole in the same format as the files in `holes/` (needed from #26 on).
- `_handles(object)` with `object is HoleData` recognises a selected hole.
- An enabled plugin is loaded by every headless editor process, including `--import` (run by `tools/run_tests.sh`
  and CI) and `--export-pack`. The plugin can't tell such a run apart by its arguments. The test run itself
  (`-s res://tests/run_tests.gd`) doesn't load editor plugins.
- `addons/<name>/*` in a preset's `exclude_filter` keeps the plugin's files out of the exported pack. Only the
  `editor_plugins/enabled` setting text remains in the exported project settings, which is harmless.

## Goals / Non-Goals

**Goals:**
- A plugin structure that #26 to #29 extend without rework: a main-screen tab and a view that a test can create.
- The hole and course data usable from editor code.
- A test that keeps the plugin out of every export preset, present and future.

**Non-Goals:**
- Reusing the game's `CourseView` to draw the hole. It is a `Node2D` built for play (ball, beam, touch input), and
  the pixel art work (#33) will change how it draws. The tool draws flat tile colours from `TileKind.COLORS`, which
  stay clear for editing whatever the game looks like.
- Any change to how the game loads or plays holes.

## Decisions

**Two scripts: an `EditorPlugin` and a plain `Control` view.**
- `addons/course_tool/plugin.gd` (`@tool`, extends `EditorPlugin`) is thin. It creates the view, puts it in the
  editor's main screen, names the tab "Course" and gives it an icon. It forwards the selected hole through
  `_handles` and `_edit`.
- `addons/course_tool/hole_view.gd` (`@tool`, extends `Control`) holds everything the spec describes: which hole
  is shown, what each cell shows, and how it follows changes.
- Why not a single plugin script: an `EditorPlugin` can't run in the test runner, so anything in it can only be
  checked by hand. Keeping it to wiring leaves the editor-only part as small as possible.
- Why not a scene file for the view: the view is one control that draws itself, and a `.tscn` would add an
  editor-owned file without adding anything.

**The view draws in `_draw()` and exposes what it draws.**
- Setting `hole` on the view shows that hole.
- Small read-only accessors return what it shows: the shown name, the shown size, whether a cell has a tile,
  and the colour of a cell that has one. Tests check those, not pixels.
- The cell size is fitted to the control's size, with whole pixels per cell, so a 10x22 hole fills the tab's
  height. How it looks is a manual check.

**The view reads the rows itself instead of calling `HoleData` methods.**
- `HoleData.width()` is the first row's length and `get_tile()` maps unknown characters to out of bounds. Both are
  right for the game, which only ever sees valid holes, and wrong for showing a broken one.
- So the view takes the width from the widest row, draws each row only as far as it goes, and draws a character
  that `TileKind.CHAR_TO_TYPE` doesn't know in a dedicated "unknown" colour that no tile type uses (a strong
  magenta).
- This keeps `HoleData` unchanged for the game. The alternative, making `width()` and `get_tile()` forgiving,
  would change game code to suit an editor view.

**`HoleData` reports its changes with `emit_changed()`.**
- `hole_name`, `par` and `rows` get setters that call `emit_changed()`. The view connects to the shown hole's
  `changed` signal and redraws.
- Resources don't emit `changed` for script properties on their own, and the inspector sets properties through these
  setters. A file reload is expected to as well; that is checked by hand (see Risks / Trade-offs). Par isn't shown yet, but #26 will show and edit it, so its setter comes now with the others.
- Alternative considered: listening to the editor's inspector and file system signals in the plugin. That only
  works inside the editor, can't be tested, and misses changes made by other editor code.
- When another hole is shown, the view disconnects from the previous one.

**`@tool` on `hole_data.gd` and `course_data.gd`, not on `course_list.gd`.**
- `course_data.gd` has `total_par()`, which the tool will use once it shows courses (#28). `course_list.gd` has
  no methods.
- `@tool` changes nothing in the game. These scripts have no `_ready`, `_process` or other callbacks that would
  start running in the editor.

**The plugin does nothing at load beyond building its UI.**
- `_enter_tree` creates the view, hides it, and adds it as a child of
  `EditorInterface.get_editor_main_screen()`. Godot's `EditorPlugin` has no add or remove call for the main
  screen (there are only ones for containers, docks and the bottom panel), and its guide to main-screen plugins
  uses `add_child` like this. `_make_visible` shows and hides the view as the tab is chosen.
- `_exit_tree`, which runs when the plugin is disabled or reloaded, takes the view out of the main screen
  (`queue_free()` removes it from its parent) and clears the plugin's reference to it. The view disconnects from
  the shown hole when it leaves the tree, so a hole that outlives the plugin doesn't keep calling into a freed view.
- No file access, no saving, no playing and no quitting at load. The headless import in CI loads the plugin too, and
  it must pass there unchanged.

**Selecting something else keeps the last hole.**
- The editor calls `_edit` only for objects `_handles` accepts, and may call it with `null` when the selection is
  cleared. The plugin ignores `null` and doesn't clear the view.

**The export check is a test that reads `export_presets.cfg`.**
- `tests/test_export_presets.gd` loads the file with `ConfigFile` and checks that every `preset.N` section's
  `exclude_filter` contains `addons/course_tool/*`. On failure it names the preset.
- It also fails if the file has no presets at all, so a broken read can't pass.
- The filter names the tool's folder rather than `addons/*`, so a runtime addon added later isn't dropped by
  accident.

**The plugin is enabled through the editor.**
- Enabling it in Project Settings > Plugins writes the `[editor_plugins]` section to `project.godot` in Godot's own
  format. That is safer than writing the section by hand.

## Risks / Trade-offs

- [Selecting a hole file may not switch to the Course tab on its own; Godot decides that for main-screen plugins]
  → The spec only asks that the tab shows the hole. Whether the tab comes to the front by itself is checked by hand
  and noted in the PR. It doesn't change the spec.
- [A reload may replace the hole object instead of updating it in place, so the view would keep listening to a
  stale copy] → Task 4.3 checks the reload path by hand. If the view doesn't follow, the plugin also listens to the
  editor's `EditorFileSystem.resources_reloaded` signal and shows the reloaded hole again. That stays a plugin-side
  fix and doesn't change the spec.
- [A plugin error during the headless import would break CI for every PR] → `_enter_tree` stays minimal. After enabling
  the plugin, run `"$GODOT" --headless --path . --import` locally before pushing; CI repeats it on every push.
- [`emit_changed()` in the setters also runs while the game loads holes] → Nothing listens to it in the game, so it
  costs one signal emission per property at load.
- [The exported project settings still name the plugin's `plugin.cfg`] → Harmless: the file isn't in the export, and
  an exported game never loads editor plugins.
