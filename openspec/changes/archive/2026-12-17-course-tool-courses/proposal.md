Issue: #28

# Proposal

## Why

The Course tab edits one hole at a time, but making a course still means editing text: a new hole file has to be
created and listed in its course file, and a new course file in `courses/course_list.tres`. The inspector cannot do it
either: a new hole made in a course's `holes` array is embedded in the course, not a file of its own, so the tool
cannot save it. The vision asks that "making a new course should not need hand-editing text files". This is the last
gap in that.

## What Changes

- A course list in the Course tab, left of the hole controls: the courses in playing order, each with its holes
  numbered by position and named. Clicking a hole shows it in the tab. A hole selected in the editor is still shown,
  and highlighted in the list when it is on a course.
- Creating a hole in a course: a blank hole, 10 by 12 rough tiles with par 0, named "New hole", in a new hole file,
  added at the end of the course. The file is written and the course saved at once, so the project never has a hole
  file half-added; a write that fails is rolled back. Its problems show at once (no tee, no cup, par), as for any
  broken hole, and the course tests fail until it is drawn, as for any hole saved broken from the tool.
- Creating a course: asks for its name, writes a new course file with one new blank hole, and adds the course at the
  end of the course list, saving the list at once. A course is never created empty, as a course needs a hole.
- Editing courses, each one step in the editor's undo history that marks the course or the list unsaved: renaming a
  course, moving a hole up or down in its course, moving a course up or down in the list, removing a hole from its
  course, and adding a draft hole to a course.
- Drafts: a hole file on no course is a draft. Removing a hole from its course makes it a draft (its file stays).
  Adding an existing hole to a course offers only drafts.
- Saving courses: the list's own Save button, the editor's save and the editor's quit prompt cover the course list and
  courses with unsaved edits, as they already do for holes.
- New rule for the game's data: a hole is on at most one course, and at most once on it. The course tests name a hole
  that breaks it. Today's data already meets it.

## Out of scope

- Deleting hole or course files, renaming files, and removing a course from the list (a course file not in the list
  fails the course tests, so it would need deleting too). The FileSystem dock does these.
- Moving a hole straight from one course to another (remove it, then add the draft to the other course).
- Renaming a hole in the course list: the inspector renames it, and the list follows.
- Undoing the creation of a hole or a course.
- Showing a course's problems, totals or par in the list; test-play (#29).
- Changing `HoleData`'s own default: a hole made through the editor's New Resource stays 0 by 0.
- Any change to the game: it reads the course list as before.

## Fit with the vision

`docs/vision.md`: "Making a new course should not need hand-editing text files. The plugin is never exported with the
game." This change does exactly that, inside the developer tool, which stays out of every export. The new data rule
only restricts how the developer arranges holes; 9-hole courses stay fine as steps towards the 18-hole courses the
vision targets. No conflict.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `course-tool`: new requirements for the course list, creating holes and courses, editing courses and saving them.
  "Undoing and redoing edits" covers course edits too and leaves creating out; "Saving holes" is about edits of a
  hole, as course edits have their own unsaved marks.
- `hole-format`: a new requirement that every hole is on at most one course, once.

## Impact

- `addons/course_tool/`: a new course list (its own script) beside the hole controls in the tab; a new script of static
  rules for courses (next free file name, moving and removing holes and courses, drafts); `hole_panel.gd` tracks and
  saves unsaved courses and the list as it does holes; `plugin.gd` passes the editor's save and quit to them.
- `scripts/course_data.gd`, `scripts/course_list.gd`: setting a property emits `changed`, as `HoleData` does, so the
  list follows edits made elsewhere. No change to the file format.
- Tests: new suites for the course rules and the course list, through temporary files under `user://`; a new check in
  `tests/test_courses.gd` for the one-course rule.
- Documentation: `README.md` (the Course tool line), `AGENTS.md` (the `addons/course_tool/` layout row and the "Hole
  files" section, which tells how to add a hole or a course). `todo.md` stays as it is: the Course tool line stays open
  while #29 is open. `docs/` holds only the vision, which is not changed.
