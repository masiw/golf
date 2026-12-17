# Tasks

## 1. One course per hole (hole-format)

- [x] 1.1 In `tests/test_courses.gd`, add a helper returning one message per hole that is on two courses of a list or
  twice on one course, naming the hole's and the courses' files, and tests for "Shipped courses" (the shipped list
  passes), "Hole on two courses", "Hole twice on a course" and "Draft hole" (built lists, as `_left_out`'s test does).
  Verify with `tools/run_tests.sh courses`

## 2. Courses follow changes

- [x] 2.1 In `scripts/course_data.gd` and `scripts/course_list.gd`, give `course_name`, `holes` and `courses` setters
  that call `emit_changed()`, and make `course_list.gd` `@tool`. Add tests in a new `tests/test_course_data.gd` that
  setting each property emits `changed`, and commit its `.gd.uid`. Verify with `tools/run_tests.sh course_data` and the
  full suite (the import picks up the `@tool` change)

## 3. Course rules

- [x] 3.1 Add `addons/course_tool/course_edit.gd` (static, preloaded, see design.md): `next_file(dir, prefix)`, moving
  an item in an array up or down, removing and inserting by identity with the old index clamped, the new blank hole's
  rows (`NEW_HOLE_SIZE`, all `HoleEdit.FILL`), and the drafts of a list among given holes. Add
  `tests/test_course_tool_course_edit.gd`: next name with no files, with gaps and past 99; moves at both ends; insert
  past the end; blank rows; drafts leave out holes on any course. Commit the `.gd.uid` of both new files. Verify with
  `tools/run_tests.sh course_edit`

## 4. Panel: courses, edits and saving

- [x] 4.1 In `hole_panel.gd`, widen `_unsaved` and `_add_marks` to any `Resource`; add `course_list`, `holes_dir`,
  `courses_dir` and `course_list_path`; make `save_all()` and `unsaved_status()` cover courses and the list, and add
  saving the courses. Add `tests/test_course_tool_panel_courses.gd` (on `tests/course_tool_project.gd`, a base with a
  small project under `user://`) with "Saving the courses", "Unsaved mark stays with its
  course" and "Closing with unsaved courses" (files in a fresh `user://` folder, removed after the test), and check the
  existing hole tests still pass. Verify with `tools/run_tests.sh course_tool_panel`
- [x] 4.2 Add the course edits as undo steps by identity (design.md table): rename (empty or blank names refused), move
  hole, move course, remove hole (not the last), add draft; each marks its course or the list. Tests in the same suite:
  "Moving a hole", "Moving a course", "Ends of the order", "Renaming a course", "Removing a hole", "Last hole of a
  course", "Adding a draft", "Undoing and redoing course edits", and "Course edits in the same history" (a paint stroke
  then a hole move undo in reverse order). Verify with `tools/run_tests.sh course_tool`
- [x] 4.3 Add creating a hole and creating a course (design.md: every new file written with its path, which
  its resource then takes, write order, `files_changed` signal, a failed write rolled back, shown and reported; file work
  through the replaceable `write_file`, `remove_file` and `report_failure`). Tests: "New hole on a course" (read the
  files back with `ResourceLoader.CACHE_MODE_IGNORE`), "New hole is shown with its problems", "Course with unsaved
  edits", "Undo after creating a hole", "New course", "Empty name", "Course list with unsaved edits", "Undo after
  creating a course", "New hole is broken until drawn" (the hole's problems match `HoleCheck.problems`), and the
  rollback: "Creating a hole fails" and "Creating a course fails", with a `write_file` that fails at each step in turn
  and a recording `report_failure` (design.md, "Testing failed writes without logged errors"), checking that no new file
  is left, the course or list is as before, and the failure is shown and reported. The runner's error check is not
  changed. Verify with `tools/run_tests.sh course_tool`

## 5. The course column

- [x] 5.1 Add `addons/course_tool/course_tree.gd` (design.md: tree, name field, buttons, `*` marks, popup of drafts, "No
  course list at ..." message, rebuilt on `changed` of the list, its courses and their holes) and add it as the panel's
  first child, wired to the panel's edits. Add `tests/test_course_tool_tree.gd`: "Courses in playing order", "Choosing a
  hole", "Hole selected in the editor" (setting the panel's hole marks it; a draft marks none), "Courses changed
  elsewhere", "No course list" (no file, and a file that is not a course list; no error logged), and that buttons are
  disabled where an edit cannot be made. Commit the `.gd.uid` of both new files. Verify with `tools/run_tests.sh
  course_tool`

## 6. Plugin wiring

- [ ] 6.1 In `plugin.gd`: load the course list on the first `_make_visible(true)` when the file exists (nothing in
  `_enter_tree`); on a hole chosen in the tree call `EditorInterface.edit_resource()`; on `files_changed` call
  `EditorInterface.get_resource_filesystem().update_file()` for each path. Verify with `tools/run_tests.sh` (the import
  loads the plugin without errors) and the manual check in 8.2

## 7. Documentation

- [ ] 7.1 Update `README.md`'s Course tool line (the course list: create holes and courses, reorder, remove a hole as a
  draft, add a draft; one course per hole) and `AGENTS.md`: the `addons/course_tool/` layout row (`course_tree.gd`,
  `course_edit.gd`, the panel saving courses), the "Hole files" section (add a hole or a course with the Course tab; by
  hand still works; a hole is on at most one course; drafts are allowed) and the `tests/` row if it names suites.
  Confirm `todo.md` stays unticked (#29 is open) and `docs/` needs no change (only `docs/vision.md`, never edited), and
  say so in the PR description. Verify by reading each changed section against the specs
- [ ] 7.2 At archive, update the Purpose of `openspec/specs/course-tool/spec.md` ("and in later changes its courses"
  becomes a statement that it shows and edits the courses too), as deltas cannot change a Purpose. Verify with `openspec
  validate --all --strict`

## 8. Final check

- [ ] 8.1 Run `openspec validate --all --strict` and `tools/run_tests.sh`, and verify both pass
- [ ] 8.2 Manual check in the editor ("Courses in the editor", "Saving courses with the editor"), on a copy of the
  project or a branch you throw away: open the Course tab, choose holes in the list (the inspector follows and the tab
  stays), move a hole and a course, rename a course, remove a hole and add it back as a draft, undo and redo each,
  create a hole and a course (the FileSystem dock shows the new files, the new hole shows its problems), Ctrl+S, then
  edit again and close the editor: it asks with the tool's message. No errors in the Output panel. Restore the files
  afterwards
- [ ] 8.3 Manual check that the game is unchanged: play the first hole once

## Workflow follow-up

- Archive the change once the user says the review is done (`/openspec-archive-change`), with task 7.2 then.
