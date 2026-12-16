# Design

## Context

See proposal.md for why. Today:

- `CourseView._draw()` (`scripts/course_view.gd`) fills each tile with `TileKind.COLORS[type]`, then
  `_draw_decoration()` adds what tells tiles apart: tree crowns, tee markers, the cup with its flag, the out-of-bounds
  stroke. It then draws thin grid lines over the whole grid. Its decoration colours (`TREE_COLOR`, `TREE_HIGHLIGHT`, the
  cup and flag colours) and `GRID_LINE` live in `course_view.gd`.
- `hole_view.gd` (the Course tab) draws only the fill, with whole-pixel cells fitted to the tab. It reads the rows
  itself so that broken holes still show: unknown characters in `UNKNOWN_COLOR`, nothing past the end of a short row.
  Tests check what it shows through `shown_name()`, `shown_size()`, `has_tile()` and `cell_color()`.
- The #25 design chose not to reuse `CourseView` in the tool: it is a `Node2D` built for play (ball, beam, touch input,
  a redraw every frame), and #33 will change how it draws.
- The #25 spike showed that static scripts such as `TileKind` and `HoleCheck` work in the editor without `@tool`.

## Goals / Non-Goals

**Goals:**
- One function draws a tile, used by the game and the tool, so the two can't drift apart.
- The game draws exactly what it draws today.

**Non-Goals:**
- Reusing `CourseView` itself in the tool (see Decisions).
- Changing the game's look in any way, including line widths or decoration sizes.
- Checking pixels in tests. Headless runs have no real renderer; the look is a manual check.

## Decisions

**A static `TileDrawing` script draws one tile into any canvas item.**
- New `scripts/tile_drawing.gd`: `class_name TileDrawing`, `extends RefCounted`, static functions only, like
  `TileKind` and `ShotRules`.
- `draw_tile(canvas: CanvasItem, type: TileKind.Type, rect: Rect2)` draws the fill in `TileKind.COLORS[type]` and then
  the decoration, scaled to the rect, exactly as `CourseView` does today.
- `draw_grid_lines(canvas: CanvasItem, rect: Rect2, grid_size: Vector2i)` draws the thin lines between and around the
  cells of a grid that fills `rect`.
- Both only work while `canvas` is in its own `_draw()`, as for any `CanvasItem.draw_*` call. The doc comment says so.
- The decoration colours and `GRID_LINE` move from `course_view.gd` into `tile_drawing.gd`. `TileKind.COLORS` stays
  where it is: it is the tile data table, and the tool's tests use it.
- Why not a child `CourseView` in the tool: it would bring play state, input handling and a redraw every frame into the
  editor, and it can't draw a broken hole (it reads tiles through `HoleData.get_tile()`, which turns unknown characters
  into out of bounds).
- Why not put the drawing in `TileKind`: `TileKind` is data (characters, colours, names). Drawing is the one part that
  #33 replaces with sprites, so it gets its own file that #33 can change without touching the tables.

**`CourseView` keeps its layout and calls the shared drawing.**
- Its tile loop calls `TileDrawing.draw_tile()` for each tile and `TileDrawing.draw_grid_lines()` once. Range shading,
  the target, beam, power bar and ball stay in `CourseView`.
- `_draw_decoration()` is removed. Fixed pixel widths stay as they are (the flagpole and the out-of-bounds stroke), so
  the game's look is unchanged.

**The tool draws known tiles with `draw_tile()` and keeps its own handling of broken holes.**
- For each cell that has a tile: a known character is drawn with `TileDrawing.draw_tile()`; an unknown character is a
  plain fill in `UNKNOWN_COLOR` with no decoration. Cells past the end of a short row stay the empty-cell colour.
- After the cells, the view draws `TileDrawing.draw_grid_lines()` over the whole grid area (the widest row by the number
  of rows), so empty cells of a ragged hole are outlined too.
- The view does not use `TileKind.from_char()` for this, because it maps unknown characters to out of bounds, which
  would hide them.

**Tests check the tile type of each cell, not pixels.**
- New accessor on the view: `cell_type(cell: Vector2i) -> int` returns the cell's `TileKind.Type`, or `NO_TYPE` (-1) for
  an unknown character or a cell without a tile. Scenario "Showing a hole" is tested through it.
- `cell_color()` stays as it is: it returns the cell's fill colour, which is still `TileKind.COLORS` of its type or
  `UNKNOWN_COLOR`, and the "Unknown character" scenario is still tested with it.
- New `tests/test_tile_drawing.gd` draws every tile type with `draw_tile()` and the grid lines from a test node's
  `_draw()`, and waits a frame. The runner fails a test that logs an error, so a broken draw call shows up.
- That the game and the tool use the same drawing is a matter of code, not behaviour. It is checked by review and by
  the manual check in scenario "Tiles drawn as in the game".

## Risks / Trade-offs

- [Fixed line widths look heavier in the tool's smaller cells, or thinner in larger ones] → Accepted: the tool shows
  what the game draws. Sprites (#33) replace these strokes anyway. If a stroke is unreadable at the tab's size, that is
  noted in the PR, not fixed here.
- [`TileDrawing` without `@tool` might not run inside the editor] → The #25 spike found static scripts work there. The
  manual check in the editor confirms it; if not, `@tool` is added to `tile_drawing.gd`, which changes nothing in the game.
- [Moving the drawing could change the game's look by accident] → The code moves as it is, with the same values. The
  manual check plays a hole and compares it with `main` before the change.
- [A new `class_name` needs an import] → `tools/run_tests.sh` imports when files are added; commit the new `.gd.uid`.
