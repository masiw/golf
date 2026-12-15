# Proposal

## Why

The game knows one course of 18 holes. Version 1.0 has three courses of 18 holes played in order (see
`docs/vision.md`), and the next features (course select, medals, unlocking, saving) all need more than one course.
To build and test those without playing 18 holes per course, the current 18 holes are split into two courses
of 9 for now. Issue #67 merges them back into one 18-hole course later. The scoring rules must therefore work
for courses of any length: today the final score always splits the round into Out and In.

Issues: #11 (a list of courses), #12 (scoring courses of any length), epic #10.

## What Changes

- The game has an ordered list of courses instead of a single course. Each course has a name.
- The current holes 1 to 9 become "Course 1" and holes 10 to 18 become "Course 2". The holes themselves do not change.
- The game starts on the first course. After a course's final score, a "Next course" button starts the next
  course on hole 1 with an empty scorecard. After the last course, "Play again" starts the first course again.
  This flow is temporary: the course select screen (#15) replaces it.
- The final score names the course and shows the total strokes and the score against par. Out and In are shown
  only when the course has more than nine holes.
- The course check in the tests covers every listed course, and fails for a course that exists in the game data
  but is not in the list.

## Out of scope

- Course select, start screen, leaving a round (#13 and its sub-issues).
- Medals, rivals, unlocking courses, personal bests and saving (#19, #61).
- New holes, reworked holes or final course names (Content milestone, #41).
- Merging the two test courses back into one 18-hole course (#67).
- Showing the course name during play; only the final score names it.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `scoring`: a round plays one course; the game starts on the first course and moves on to the next one after
  its final score; the final score names the course and shows Out and In only for courses of more than nine holes.
- `hole-format`: the game's courses form an ordered list of at least one named course, and the course check
  covers every listed course and finds courses left out of the list.

## Impact

- `scripts/game.gd`: plays a course from the list, tracks the current course, new button flow after the final
  score, and a development setting for the course to start on.
- New `CourseList` resource script and `courses/course_list.tres`; `courses/main_course.tres` is replaced by
  `courses/course_01.tres` and `courses/course_02.tres`.
- `scripts/scoring.gd`: a rule for when Out and In are shown.
- Tests: `tests/test_courses.gd`, `tests/test_scoring.gd`, `tests/test_main_scene.gd`.
- `AGENTS.md`: layout table and the "Hole files" section, which name `main_course.tres`.
- No change to hole files, the hole format itself, shots or clubs. No save data exists yet, so nothing breaks
  for players.
