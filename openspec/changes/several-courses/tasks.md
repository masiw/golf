# Tasks

## 1. Course list data

- [x] 1.1 Add `scripts/course_list.gd` (`class_name CourseList`, typed `courses: Array[CourseData]`, `##` doc comment) and commit its `.gd.uid` after the import in `tools/run_tests.sh`
- [x] 1.2 Replace `courses/main_course.tres` with `courses/course_01.tres` ("Course 1", holes 01 to 09) and `courses/course_02.tres` ("Course 2", holes 10 to 18), keeping Godot's `.tres` format; verify both load in the course tests
- [x] 1.3 Add `courses/course_list.tres` listing course 1 then course 2
- [x] 1.4 In `tests/test_courses.gd`, check every course in the list (holes as today, at least one course, non-empty name) for the "Shipped course list" scenario, and keep the existing hole scenarios passing against the listed courses
- [x] 1.5 Add the check for courses left out of the list: a function that compares the course files in `res://courses/` with the list, run on the shipped data and, for the "Course left out of the list" scenario, on a made-up list missing a course, where it must name that course's file
- [x] 1.6 Update `AGENTS.md` (layout table, "Hole files", data review rule) so it names `course_list.tres` and the per-course files instead of `main_course.tres`; verify with `grep -rn main_course` returning nothing outside `openspec/changes/`

## 2. Scoring rule for Out and In

- [x] 2.1 Add `Scoring.shows_out_in(hole_count)` (true only above nine holes) with tests in `tests/test_scoring.gd` for 9 and 18 holes; keep the existing `front_nine` tests passing

## 3. Round flow across courses

- [x] 3.1 In `scripts/game.gd`, replace the preloaded `course_data` with an exported `course_list`, add `course_index` and the `start_course` development setting, and start rounds with `_start_round(index, first_hole)` so the development settings apply to the first round only
- [x] 3.2 Change the final score text to the course name, total strokes and round score, adding Out and In only when `Scoring.shows_out_in` holds; the button reads "Next course" or "Play again"
- [x] 3.3 Make the result button after the final score start the next course on hole 1 with an empty scorecard, or the first course after the last one
- [x] 3.4 Update `tests/test_main_scene.gd`: `_main()` takes courses and wraps them in a `CourseList`, `test_every_hole_starts` covers every hole of every listed course, and the round tests keep passing
- [x] 3.5 Add scene tests for the scoring scenarios: "Starting the game" (first course, hole 1), "Final score of a nine-hole course" (no Out/In, course name shown), "Final score of an eighteen-hole course" (Out and In shown), "Going to the next course", "Playing again" after the last course, and "Only one course"

## 4. Verification

- [x] 4.1 Run `openspec validate --all --strict` and `tools/run_tests.sh`; both pass
- [ ] 4.2 Manual check in the game: play course 1 to its final score (course name, no Out/In, "Next course"), continue into course 2, and finish it to see "Play again" return to course 1; use `start_course`/`start_hole` to shorten the run

## Workflow follow-up

- After review, run `/openspec-archive-change` and commit `docs(spec): archive several-courses` as the last commit before merging.
