# Tasks

## 1. Hole check without the border rule

- [x] 1.1 In `tests/test_courses.gd`, remove the border check from `_problems()` and the "border tile" case from `test_broken_holes_are_reported` (scenario "Broken hole"); verify with `tools/run_tests.sh courses`
- [x] 1.2 Add a test that a hole with tee, fairway, green and cup tiles on its edge and no `X` tile anywhere has no problems (scenario "Playable tiles on the edge"); verify it passes with `tools/run_tests.sh courses`
- [x] 1.3 Check that `test_valid_hole_has_no_problems` still covers scenario "Valid hole" and the cup tests still cover "Cup only diagonally next to green"; update the comment on `VALID_ROWS` if it no longer describes the rules

## 2. Strip the border from the holes

- [x] 2.1 Remove the first and last row and the first and last column from `holes/hole_01.tres` to `holes/hole_18.tres`, after checking that each removed tile is `X`; change nothing else in the files. Verify every hole is 10 wide and 12, 16 or 22 tall, and that holes 7 and 13 keep their `X` column on the edge
- [x] 2.2 Verify with `tools/run_tests.sh` that the course check passes for every hole and that `test_every_hole_starts` still passes

## 3. Documentation

- [x] 3.1 Update `AGENTS.md`, "Hole files": replace "Existing holes are 12 wide × 18 tall" with the new sizes, and say that the grid edge is the course boundary, so holes need no border of `X` tiles
- [x] 3.2 Confirm that `README.md`, `todo.md` and `docs/` (not `docs/vision.md`) say nothing about the border or hole sizes, and note in the PR description that they need no change

## 4. Final check

- [x] 4.1 Run `tools/run_tests.sh` and verify it exits 0
- [x] 4.2 Manual check in the game: play a few holes (including 7, 13 and one 22-tall hole) and verify the course fills more of the screen, tiles reach the grid edge, and a shot past the edge is out of bounds with one penalty stroke

## Workflow follow-up

- Archive the change once the user says the review is done (`/openspec-archive-change`).
- Separate visual pull request: draw `X` tiles and the space around the grid as shaded rough with a boundary line.
