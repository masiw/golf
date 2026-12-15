Issue: #72

# Proposal

## Why

Every hole has to be framed by a border of out-of-bounds (`X`) tiles. The border takes two columns and two rows
of every hole, which is screen space that no shot can use, and it makes the course look boxed in. The rules already
treat any position outside the grid as out of bounds, so the border adds nothing a player needs: the grid edge can be
the boundary itself.

## What Changes

- A hole no longer needs a border of out-of-bounds tiles. Any tile may be on the grid edge; the edge itself is the
  course boundary, and a ball that comes to rest outside the grid is out of bounds, as it already is today.
- `X` tiles stay in the hole format and may be used anywhere in a hole, for out of bounds that comes into the course.
- The border is stripped from all 18 holes, so each loses its outer ring of tiles and the remaining tiles are drawn
  larger. Holes 7 and 13, which have a second column of `X` along one side, keep that column on the new edge.
  The holes do not change otherwise.

## Out of scope

- How out of bounds looks: drawing `X` tiles and the space around the grid as shaded rough with a boundary line is a
  separate visual pull request without a spec change.
- Shrinking the HUD or moving parts of it over the course (a later change).
- Redesigning holes to use the freed space, such as wider holes (Content milestone, #41).
- Changes to how shots resolve: out of bounds, water drops and trees keep their current rules.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `hole-format`: the course check no longer requires a border of out-of-bounds tiles; a hole with playable tiles on
  its edge is valid.

## Impact

- `holes/hole_01.tres` to `holes/hole_18.tres`: outer ring removed. Holes become 10 tiles wide and 12, 16 or 22 tall.
  Positions in a hole shift by one column and one row.
- `tests/test_courses.gd`: the border check is removed from the hole checks; its tests are updated.
- No change to `scripts/`: the rules already treat positions outside the grid as out of bounds, and the layout already
  fits holes of any size. Until the visual pull request lands, the course simply ends at the grid edge.
- No save data exists yet, so no player data breaks.
- Documentation: `AGENTS.md` ("Hole files" gives the size of the existing holes, which changes). `README.md`, `todo.md`
  and `docs/` do not describe the border or hole sizes and need no change.
- Fits `docs/vision.md`: it changes no scope item, and the course design tool there gets one rule fewer to check.
