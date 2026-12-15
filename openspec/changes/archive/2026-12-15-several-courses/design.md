# Design

## Context

`game.gd` preloads one `CourseData` (`courses/main_course.tres`, 18 holes) and has two development settings,
`start_hole` (1 to 18) and the injected `course_data` that `tests/test_main_scene.gd` replaces with a small test
course. `_start_round()` applies `start_hole` on every round, including "Play again". The final score always
shows `Out %d   In %d` from `Scoring.front_nine()`. `tests/test_courses.gd` loads every `.tres` in
`res://courses/` as a `CourseData`. See proposal.md for why this changes.

## Goals / Non-Goals

**Goals:**
- One place that lists the courses in order, read by the game and the tests.
- Round flow across courses that the course select screen (#15) can later replace without touching scoring.
- Out/In logic that works for 9-hole test courses now and 18-hole courses later (#67).

**Non-Goals:**
- A stable course id for saves. A course's resource path is enough until saving (#20) needs one.
- Moving hole files into per-course folders.

## Decisions

### A `CourseList` resource in `courses/course_list.tres`
New `scripts/course_list.gd`: `class_name CourseList extends Resource` with `@export var courses: Array[CourseData]`.
The courses become `courses/course_01.tres` ("Course 1", holes 01 to 09) and `courses/course_02.tres`
("Course 2", holes 10 to 18); `main_course.tres` is deleted.

- *Alternative: a `const` array of preloads in a script.* Simpler, but the course plugin (#28) will edit the
  order of courses, and editing a resource is easier for a tool than editing a script.
- *Alternative: the order of files in the folder.* Implicit; renaming a file would reorder the game.

### Tests check the list and look for courses left out
`test_courses.gd` checks every course in the list (holes as today, plus a non-empty name and a non-empty list).
A second test scans `res://courses/` and loads each `.tres` other than the list itself; any `CourseData` that is
not in the list fails with its file name. This keeps the existing folder scan as a safety net.

### `game.gd` holds the list and the current course index
`@export var course_list: CourseList` preloads `course_list.tres`. `course_index` is the current course, and
`course_data` stays as the current course, set at the start of each round, so the rest of `game.gd` does not
change. New development setting `@export var start_course := 1` next to `start_hole`.

- `_start_round(index, first_hole)` starts course `index` (0-based) at `first_hole` (1-based), clamping both.
  `_ready()` calls it with `start_course - 1` and `start_hole`, since `start_course` is 1-based like `start_hole`; "Next course" and "Play again" call it with hole 1, so the
  development settings apply only to the first round. This is a small change for the developer: today
  "Play again" goes back to `start_hole`.
- The result button keeps one handler: after the final score, it starts `course_index + 1`, or course 0 after the
  last course. Its text is "Next course" or "Play again" from the same check.
- Tests inject a `CourseList` instead of a `CourseData`. The `_main()` helper wraps given courses into a list.

### Out/In as a scoring rule
`Scoring.shows_out_in(hole_count: int) -> bool` returns `hole_count > FRONT_NINE`. `front_nine()` stays.
The final score text becomes `"%s complete\n%s (%s)"`, with `"\nOut %d   In %d"` appended when the rule holds.
Keeping the threshold in `Scoring` puts the rule where it is tested directly, as AGENTS.md asks.

## Risks / Trade-offs

- [The "Next course" flow is temporary and will be replaced by course select] → It lives in the result button
  handler only; the spec scenario is modified then, in the screen flow change (#13).
- [Hand-written `.tres` files can break Godot's format] → Copy the structure of `main_course.tres` exactly; the
  course tests load every file, so a broken file fails the run.
- [`start_hole` can point past the end of a 9-hole course] → It is already clamped to the course's hole count.
- [Course 2 reachable in the game only after playing course 1] → `start_course` covers testing in the editor.

## Migration Plan

No player data exists yet, so nothing to migrate. Rolling back is reverting the PR.
