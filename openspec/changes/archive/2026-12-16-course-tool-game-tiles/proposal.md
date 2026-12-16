Issue: #84

# Proposal

## Why

The Course tab draws each tile as a flat square in its tile type's colour, and some tile types share a colour: the cup
looks like green, trees look like rough, and the tee is close to green and fringe. A misplaced cup or tree can't be
seen. The game tells these tiles apart only by what it draws on top of the colour (the flag and cup, tree crowns, tee
markers, the out-of-bounds stroke). Painting tiles (#26) needs a view where every tile can be recognised, so this comes
first.

## What Changes

- The Course tab draws each tile the way the game draws it, decorations included, so every tile type the game tells
  apart can also be told apart in the tool.
- The game and the tool share one way of drawing a tile. When the game's look changes, such as the move to sprites
  (#33), the tool follows without a change of its own.
- The tab also draws the game's thin grid lines between tiles, so neighbouring tiles of the same type stay countable.
- The game looks and plays exactly as before. Its tile drawing moves into the shared code unchanged.
- Broken holes are shown as before: an unknown character keeps its own colour that no tile type uses, and cells past
  the end of a short row stay empty.

## Out of scope

- Painting tiles, resizing, par and saving (#26), live hole-format checks (#27), courses (#28), test-play (#29),
  undo and redo (#83).
- Any change to how the game looks: no new colours, decorations or sprites. Sprites come with #33.
- Drawing the ball, aiming beam, range shading or anything else of play in the tool.

## Fit with the vision

`docs/vision.md` asks for a course design tool that paints tiles and shows the hole. This change makes the shown hole
readable before painting is added. It changes nothing a player sees.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `course-tool`: "Selecting a hole shows it" changes from "each tile in the colour of its tile type" to "each tile drawn
  as the game draws a tile of that type", with a manual check that tiles sharing a colour can be told apart.

## Impact

- New shared tile drawing in `scripts/` (with its `.gd.uid` file), used by `scripts/course_view.gd` and
  `addons/course_tool/hole_view.gd`.
- `scripts/course_view.gd`: its tile fill and decorations move to the shared drawing. No change in how the game looks.
- `addons/course_tool/hole_view.gd`: draws tiles with the shared drawing and grid lines, and tells tests which tile type
  each cell shows.
- `tests/test_course_tool_view.gd`: checks the tile type of every cell. A new test for the shared drawing checks that
  every tile type draws without errors.
- Documentation: `AGENTS.md` (layout table: the new script, and the descriptions of `course_view.gd` and the course
  tool). `README.md`, `todo.md` and `docs/` need no change: the README line about the Course tab stays true, and
  `todo.md`'s Course tool line stays open until #26 to #29 are done.
