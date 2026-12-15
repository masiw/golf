# Design

## Context

See proposal.md for why. The pieces this change touches already work without the border:

- A position outside the grid already reads as out of bounds, and a shot that ends there is already replayed with a
  penalty (`shot-resolution`, scenario "Off the grid", covered by `tests/test_shot_rules.gd`).
- A straight shot from inside the grid cannot leave it and come back, so the tiles it crossed before landing in water
  are always inside the grid. The water drop needs no change.
- The cup check reads the tiles next to the cup; off the grid those read as out of bounds, not green, so a cup on the
  edge is checked correctly.
- The game fits each hole between the HUD bars from its own size, so smaller holes simply get larger tiles.

So the change is the hole check in the tests plus the hole data.

## Goals / Non-Goals

**Goals:**
- Drop the border rule and strip the border from the existing holes without changing their layout otherwise.

**Non-Goals:**
- Any change to `scripts/` or to how out of bounds is drawn (see proposal.md, Out of scope).
- Redesigning holes 7 and 13, whose extra `X` column now sits on the edge.

## Decisions

**Strip the ring, don't repaint it.** Each hole loses its first and last row and column, which the current check
guarantees are all `X`. The alternative, replacing the ring with rough or trees to keep holes 12 wide, means
designing 18 hole edges that the Content milestone (#41) replaces anyway. Stripping is mechanical and keeps the
holes as they play today, one tile smaller on every side. The stripping is done once by hand or with a throwaway
script, not with a tool kept in the repository.

**Keep `X` tiles allowed everywhere.** Out of bounds that comes into the course is still a design tool (holes 7 and
13 use it). The edge is no longer special: the check gains no rule about which tiles may sit there.

**Keep the edge test as a check of the rule, not of the data.** The new scenario "Playable tiles on the edge" gets a
test with a small hand-written hole that has no `X` at all, so it keeps passing even if every shipped hole happened to
have `X` on its edge.

## Risks / Trade-offs

- [Until the visual pull request lands, the course ends abruptly at the grid edge, and the ball flies off over the
  plain background] → Acceptable for one step; the visual change is the next pull request. Checked by playing.
- [Positions in every hole shift by one column and one row] → Nothing stores positions in holes: no save data exists
  and the scene tests use their own test hole. The course check runs on every hole after the stripping.
- [Holes 7 and 13 now have an `X` column on the edge, which is out of bounds twice over] → Harmless for the rules; the
  holes are replaced in the Content milestone.
