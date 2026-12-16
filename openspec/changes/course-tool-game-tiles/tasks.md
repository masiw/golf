# Tasks

## 1. Shared tile drawing, used by the game

- [ ] 1.1 Create `scripts/tile_drawing.gd` (`class_name TileDrawing`, `extends RefCounted`, static functions only; see design.md): `draw_tile(canvas, type, rect)` with the fill from `TileKind.COLORS` and the decoration code moved unchanged from `CourseView._draw_decoration()`, and `draw_grid_lines(canvas, rect, grid_size)` with the lines from `CourseView._draw()`. Move `TREE_COLOR`, `TREE_HIGHLIGHT`, the cup and flag colours and `GRID_LINE` into it. Doc comments say both functions only work from the canvas item's own `_draw()`. Verify the `.gd.uid` file is created by the next `tools/run_tests.sh` run
- [ ] 1.2 Add `tests/test_tile_drawing.gd`: a test node whose `_draw()` calls `TileDrawing.draw_tile()` for every value of `TileKind.Type` and `TileDrawing.draw_grid_lines()` once; add it with `add_node()` and wait two frames, so a failing draw call logs an error and fails the test. Verify with `tools/run_tests.sh tile_drawing`
- [ ] 1.3 Make `scripts/course_view.gd` draw each tile with `TileDrawing.draw_tile()` and the grid with `TileDrawing.draw_grid_lines()`, remove `_draw_decoration()` and the moved constants, and keep range shading, target, beam, power bar and ball as they are. Verify with `tools/run_tests.sh` (`test_main_scene.gd` still passes) and, in task 3.2, by a manual comparison with `main`
- [ ] 1.4 Update `AGENTS.md`'s layout table: add `scripts/tile_drawing.gd` (static tile drawing shared by the course view and the course tool) and change the `scripts/course_view.gd` line so it says tiles are drawn with `TileDrawing`. Verify the table lists the new file

## 2. The Course tab draws tiles as the game does

- [ ] 2.1 Add `NO_TYPE` (-1) and `cell_type(cell: Vector2i) -> int` to `addons/course_tool/hole_view.gd`: the cell's `TileKind.Type`, or `NO_TYPE` for an unknown character or a cell without a tile (not through `TileKind.from_char()`; see design.md). In `tests/test_course_tool_view.gd`, extend `_assert_cells_match` to check `cell_type()` against `TileKind.CHAR_TO_TYPE` for every cell (scenario "Showing a hole"), and add checks that an unknown character and a cell past the end of a short row give `NO_TYPE`. Verify with `tools/run_tests.sh course_tool`
- [ ] 2.2 Change `hole_view.gd`'s `_draw()`: draw each known tile with `TileDrawing.draw_tile()`, an unknown character as a plain `UNKNOWN_COLOR` fill, cells past a short row as the empty-cell colour, then `TileDrawing.draw_grid_lines()` over the whole grid area. Keep `cell_color()` as it is. Verify with `tools/run_tests.sh course_tool` (the existing tests draw a frame and fail on logged errors)
- [ ] 2.3 Update the `addons/course_tool/` line in `AGENTS.md`'s layout table if its description of `hole_view.gd` no longer fits (it shows the hole with the game's tile drawing). Confirm `README.md`'s Course tool line, `todo.md` (stays unticked: #26 to #29 are open) and `docs/` (not `docs/vision.md`) need no change, and say so in the PR description

## 3. Final check

- [ ] 3.1 Run `openspec validate --all --strict` and `tools/run_tests.sh`, and verify both pass
- [ ] 3.2 Manual check in the game: play a hole that has every tile type (`holes/` has trees, water, bunkers, tee, cup and out of bounds across the first course) and compare it with a screenshot from `main`; the tiles, decorations and grid lines look the same
- [ ] 3.3 Manual check in the editor (scenario "Tiles drawn as in the game"): select holes from the first course in the Course tab; the cup shows its flag and can be told apart from green, trees show their crowns and can be told apart from rough, the tee shows its markers, out of bounds shows its stroke, and grid lines separate the cells. A hole with an unknown character still shows it in magenta, without errors in the Output panel. Note in the PR how the strokes read at the tab's cell size

## Workflow follow-up

- Archive the change once the user says the review is done (`/openspec-archive-change`).
- #26 (painting) is blocked by this change and can be proposed once it is merged.
