Issue: #26

# Proposal

## Why

The Course tab only shows a hole. Changing a hole still means hand-editing its `.tres` file: counting characters in a
row string to move a bunker, adding a row by copying a string, typing par. `docs/vision.md` asks for a design tool that
paints tiles, sets par and saves the hole file, so that a new course needs no hand-edited text. The tab now draws every
tile as the game does (#84), so editing can build on it.

## What Changes

- A palette in the Course tab with every tile type. Clicking a cell paints it with the selected type; dragging paints
  every cell the pointer passes over, without gaps when the mouse moves fast.
- Buttons to add or remove a row at the top or bottom and a column at the left or right. New tiles are rough. A hole
  stays at least 1 by 1 and no larger than a maximum set in the tool.
- Adding or removing a column makes every row the same width, so a hole with rows of different widths can be repaired.
- Par can be set to 3, 4 or 5. A hole whose file has another par shows it unchanged until one is chosen.
- The tab marks a hole edited in it as unsaved. A Save button writes it to its own file. The editor's own save also
  saves edited holes, and quitting the editor with unsaved holes asks first, so edits are not lost.
- A hole that is not a file of its own can be edited, but the tool does not offer to save it.
- The tab stays usable on broken holes: painting over an unknown character replaces it; cells past the end of a short
  row cannot be painted until a column change evens the rows.

## Out of scope

- Undo and redo (#83). Strokes are kept as one unit internally, so #83 can make each one a single undo step.
- Live hole-format checks (#27): the tool lets you build a hole without a tee or cup, and does not say so yet.
- Creating holes, renaming them, adding them to courses (#28) and test-play (#29).
- Brushes larger than one tile, fill, picking a tile type from the grid, and keyboard shortcuts.
- Any change to the game or to the hole file format.

## Fit with the vision

`docs/vision.md` lists exactly this for the course design tool: "It paints tiles on the grid, sets par ... and saves the
hole file." The tool stays a developer tool and is never exported. No conflict.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `course-tool`: "Selecting a hole shows it" drops "read-only". New requirements for painting tiles, resizing the grid,
  setting par, and saving with unsaved changes marked.

## Impact

- `addons/course_tool/`: a new script with the editing rules on rows (paint, stroke line, add and remove rows and
  columns), a new panel with the palette, resize and par controls and Save around the existing view, painting input in
  `hole_view.gd`, and the plugin's save hooks in `plugin.gd`. Each new script gets its `.gd.uid` file.
- Tests: a new suite for the editing rules, painting through the view, and the panel (par, save, unsaved marking).
- No change to `scripts/`, hole files or the game.
- Documentation: `README.md` (the Course tool line: it now edits and saves holes), `AGENTS.md` (the `addons/course_tool/`
  layout row and "read-only for now" in "Hole files"), and the course-tool spec's Purpose, which says editing comes "in
  later changes". `todo.md` stays as it is: the Course tool line stays open while #27 to #29 are open. `docs/` holds only
  the vision, which is not changed.
