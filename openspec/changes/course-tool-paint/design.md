# Design

## Context

The Course tab is `addons/course_tool/plugin.gd` (wiring) and `hole_view.gd`, a `Control` that draws the selected hole
in `_draw()` and follows the hole's `changed` signal. `HoleData.rows` is a `PackedStringArray`; its setter emits
`changed`, but assigning to one element of the array does not go through the setter. Tests load the addon's scripts by
`preload` (the addon has no `class_name`s) and drive the view directly; the plugin itself only runs in the editor.
Enabled plugins also load during headless imports and exports, so `_enter_tree` must not touch files.

## Goals / Non-Goals

**Goals:**
- Editing rules that can be tested without the editor or input events, including broken holes.
- Painting through real input events in tests, so the pointer-to-cell mapping is tested too.
- No edit lost by switching holes or closing the editor.

**Non-Goals:**
- Undo/redo (#83), though a stroke is a unit it can wrap later.
- Tracking edits made outside the tool (inspector, text editor) as unsaved. The editor owns those.

## Decisions

### Editing rules in a static script: `addons/course_tool/hole_edit.gd`
Static functions on `PackedStringArray` that return new rows and never change their input: `paint(rows, cell, c)`,
`line(from, to) -> Array[Vector2i]`, `add_row(rows, at_top)`, `remove_row(rows, at_top)`, `add_column(rows, at_left)`,
`remove_column(rows, at_left)`, plus `MAX_SIZE` and `FILL := "R"`. Like `HoleCheck`, they are tested directly
(`tests/test_course_tool_edit.gd`). Removing past the minimum or adding past `MAX_SIZE` returns the rows unchanged; the
panel also disables those buttons. Column changes first pad every row to the widest width with `FILL`, then add or cut,
which evens out ragged rows. `paint` leaves rows unchanged for a cell without a tile.
Preloaded, not a `class_name`, so the addon adds nothing to the game's global class list.
*Alternative:* put the rules in `HoleData`. Rejected: the game never edits holes, and `scripts/` ships.

`MAX_SIZE` is a tool constant (larger than the tallest existing hole, 10 × 22); the hole-format spec sets no size, and
#27 leaves size unchecked.

### One `rows` assignment per edit
Each edit computes new rows and assigns `hole.rows = new_rows` once, only if they differ. The setter emits `changed`,
so the view redraws through its existing listener and the inspector stays in step. A stroke paints the line from the
last cell to the current one in one assignment per motion event. Equal rows mean no assignment and no unsaved mark,
which covers "painting with the type a cell already has".

### Painting input lives in the view
`hole_view.gd` gets `paint_type: TileKind.Type` and handles `_gui_input`: left button down starts a stroke at the cell
under the pointer, motion with the button held paints `HoleEdit.line(last_cell, cell)`, button up ends it. The grid
layout (origin, pixels per cell) moves out of `_draw()` into one function used by both drawing and `cell_at(position)`,
so they cannot disagree. Pressing outside the grid starts no stroke. The view emits `edited` after each change, so the
panel can mark the hole without knowing how it was edited. `line` uses integer Bresenham, so a fast drag leaves no gaps.

### A panel around the view: `addons/course_tool/hole_panel.gd`
An `HBoxContainer` built in code. On the left, a sidebar: the palette (buttons in a `ButtonGroup`, one per
`TileKind.Type`, in a two-column grid, each with the tile's colour as an icon and its name as text, since rough and
trees, and green and the cup, share a colour), par buttons 3/4/5 in a `ButtonGroup` with `allow_unpress` off, and a
Save button. On the right, a board with the `HoleView`, which keeps drawing the title with an "unsaved" marker, and a
+/− pair of resize buttons against the middle of each side of the grid. The view keeps a margin free around the grid
for them and gives the panel the grid's rectangle, so the buttons follow the grid as it changes shape.
The plugin adds the panel to the main screen instead of the view and sets `panel.hole`.
Par buttons: none is pressed when the hole's par is not 3–5, and the toolbar shows the par number, so par 0 is never
silently replaced.

### Unsaved holes tracked by the panel
The panel keeps `_unsaved: Dictionary` (HoleData → true). Any edit from the tool adds the hole; saving removes it.
Keyed by the resource, not its path, so it survives switching holes; the strong reference keeps an edited hole in
memory until it is saved, which is what we want. `is_unsaved(hole)`, `can_save(hole)` (the hole has a path of its own:
non-empty and without `::`), `save(hole) -> Error` (`ResourceSaver.save(hole)`) and `save_all()`.
`ResourceSaver.save` keeps the file's uid and writes the same text format as the editor, so hole diffs stay readable.

### Editor save hooks in the plugin
`plugin.gd` overrides `_save_external_data()` → `panel.save_all()`, and `_get_unsaved_status(for_scene)`: for an empty
`for_scene` (closing the editor) it returns `panel.unsaved_status()`, otherwise "" (holes belong to no scene). That
message lists every unsaved hole: those with a file of their own by path, to be saved, and the others by path or name,
as ones the tool cannot save, so their edits are never dropped without a warning. The editor shows its save/discard dialog and calls `_save_external_data()` on save. Neither runs at import or
export, so the headless rule holds. Checked by hand.

### Tests
- `tests/test_course_tool_edit.gd`: every rule above, including ragged rows, no rows, the size limits and lines in all
  eight directions.
- `tests/test_course_tool_view.gd`: painting through `InputEventMouseButton`/`InputEventMouseMotion` sent to
  `_gui_input` at cell centres computed from the view's layout; presses outside the grid; motion without a press.
- `tests/test_course_tool_panel.gd`: palette has every type, par buttons, resize buttons and their disabled state at
  the limits, unsaved marking per hole, and saving: a hole that took over a `user://` path is edited, saved, and read
  back with `ResourceLoader.CACHE_MODE_IGNORE`; the file is deleted after the test.

## Risks / Trade-offs

- [A file reloaded from disk while it has unsaved edits replaces them, but the hole stays marked unsaved] → Rare for a
  solo developer; saving again writes the reloaded state. Revisit with #83, which looks at the editor's own unsaved
  tracking.
- [Edits made in the inspector are not marked unsaved by the tool] → The inspector is not the way to edit holes once
  the tool paints; documented in the spec's requirement text ("every edit made in the course tool").
- [Whether the editor calls `_save_external_data()` on Ctrl+S when no scene is open] → Part of the manual check; the
  Save button always works. Note the result in the PR.
- [Saving a hole rewrites its file in the editor's format] → Hand-written files already use that format; the first save
  of each file is checked in the diff.
