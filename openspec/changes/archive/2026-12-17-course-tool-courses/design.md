# Design

## Context

The Course tab is `hole_panel.gd`, an `HBoxContainer`: a sidebar (palette, par, checks, Save) left of a board with the
hole view and the resize buttons. It shows the hole the editor selects (`plugin._edit`), tracks unsaved holes in
`_unsaved: Dictionary[HoleData, bool]`, records every edit as one step in `undo_redo` (the editor's
`EditorUndoRedoManager`, or in tests a core `UndoRedo`, with `_start_action` and `_add_marks` papering over the
difference), and saves through `ResourceSaver`. The plugin forwards the editor's save (`_save_external_data`) and quit
prompt (`_get_unsaved_status`) to it. `_enter_tree` builds the UI only: no file access in headless editor runs.

The data: `courses/course_list.tres` (`CourseList.courses: Array[CourseData]`), `courses/course_NN.tres`
(`CourseData.course_name`, `holes: Array[HoleData]`), `holes/hole_NN.tres`. `HoleData` emits `changed` from its
setters; `CourseData` and `CourseList` do not, and `CourseList` is not `@tool`.

## Goals / Non-Goals

**Goals:**
- The panel stays the one owner of undo, unsaved marks and saving, now for holes, courses and the list alike, so the
  editor's save and quit keep a single path.
- Course rules (file names, moves, drafts) are static functions, tested without the UI, like `hole_edit.gd`.

**Non-Goals:**
- Drag and drop in the list. Buttons are enough for 18 holes and simpler to test.
- Keeping the editor's FileSystem dock or open inspectors in step beyond telling the editor a file was written.

## Decisions

### Layout: a course column left of the hole sidebar

A new `addons/course_tool/course_tree.gd`, a `VBoxContainer` with a `Tree` (courses as top items, their holes as
children, "3  Dogleg right"), a name field for the chosen course, and buttons: Up, Down, Remove from course, New hole,
Add draft (a popup menu of the drafts), New course, Save courses. The panel adds it as its first child, so the tab
reads courses | hole sidebar | board. A trailing `*` marks unsaved courses, the list (on a heading above the tree) and
unsaved holes. Buttons that cannot act (first item up, last hole of a course) are disabled, as the resize buttons are at a
limit. Drafts are only looked for when their menu opens, so without any it says "No drafts". A hole embedded in the
course file cannot be removed either: it has no file to stay a draft in.

`course_tree.gd` only shows and asks: it emits signals (`hole_chosen`, `move_requested`, `new_hole_requested`, ...)
and the panel makes the edits. It is not called `course_list.gd`, which would mirror `scripts/course_list.gd`.

Alternative: a separate panel owning courses. Rejected: two owners of unsaved state and undo would need to agree for
the editor's save and quit, which is where the hole work spent most of its effort.

### Choosing a hole goes through the editor

Choosing a hole in the tree sets the panel's hole and emits `hole_chosen`, for which the plugin calls
`EditorInterface.edit_resource(hole)`, so the inspector shows it too (where it is renamed). The `_edit` this causes
finds the hole already shown and changes nothing. In tests, with no editor, the panel works the same without it.

What is chosen in the tree (a course or a hole, for the buttons to act on) is apart from the hole shown, which is
marked with a background: choosing a course keeps its marked hole.

### Unsaved marks and saving for every resource

`_unsaved` becomes `Dictionary[Resource, bool]`. `save_all` writes every unsaved hole, course and the list;
`unsaved_status` lists their files under one question. The "Save courses" button saves the list and every unsaved
course; the existing Save keeps saving the shown hole. `_add_marks` takes any resource.

### Course edits as undo steps by identity, not whole arrays

A step does not set `holes` or `courses` to a stored array. That would break with creating, which is no step: undoing
an earlier move would put back an array without the hole created since. Instead each step calls panel methods that act
on one item by identity:

| Edit | Do | Undo |
|---|---|---|
| Move hole or course | move item to index i±1 | move item to index i |
| Remove hole from course | remove item | insert item at its old index, clamped |
| Add draft | insert item at the end index n | remove item |
| Rename course | `course_name` property | `course_name` property |

Each method assigns a new array, so the setter emits `changed`, and marks the course or list unsaved. Creating appends
at the end, so the indices of the items before it do not move. Redoing an "add draft" after a creation puts the draft
at index n, before the created hole; that is acceptable. History is linear, so undo can never put a hole on a second
course: the add to the other course is undone first.

### Creating writes at once, in dependency order

New hole: a `HoleData` with "New hole", par 0 and `NEW_HOLE_SIZE` (10 by 12, the width and the shortest height of the
existing holes) rows of `HoleEdit.FILL`. A new resource has no `resource_path`, so every new file is written with an
explicit path, from `next_file`, and the resource then takes that path (`take_over_path`). Saving does not set it, not
even with `FLAG_CHANGE_PATH`, which only lasts while the file is written; without a path, the hole would be embedded in
the course instead of referred to. Existing files (the course a hole joins, the list) are saved to their
own path. New hole: the hole file at the next `hole_NN.tres`, then the hole appended to the course and the course saved
(with any unsaved edits it had). New course: a `CourseData` with the given name and the new hole, then the hole file,
the course file at the next `course_NN.tres`, the course appended to the list and the list saved. Rows are not a
default, so the file always has them; `HoleData`'s default stays empty.
Afterwards the panel emits `files_changed(paths)` with the new files, written or removed again by a rollback, and the
plugin calls the editor's `get_resource_filesystem().update_file()` for each, so the dock shows what is there.

A write that fails stops the sequence and rolls it back, so a failed creation leaves the project as it was: the files
this creation wrote are removed (`DirAccess.remove_absolute`), the hole or course appended in memory is taken out
again, and the course or list keeps the unsaved mark and edits it had. The failure is logged and shown as saving does.
Without the rollback, a course file left out of a list that failed to save would fail the course tests. If removing a
file fails too, that is logged and shown with the path, for the developer to delete by hand.

A failed write can leave part of a file, so writing over an existing file (here and when saving) first copies it to
`<file>.bak` and renames that back on failure; on success the copy is removed. If the copy cannot be made, the file is
not written at all. If it cannot be put back, the message names the copy, and the panel remembers it: the next save
uses that copy instead of making one of the file, which may be damaged. A course or list left so by a failed creation
is marked unsaved, so saving repairs it and closing asks. Other copies found there are never used or
replaced; a new one gets a free name (`.bak2`, ...), as an old one may be out of date or the only good version. Writing to a temporary file and renaming it
over the old one was rejected: the editor would give the temporary path a UID of its own and write that into the file.

### Testing failed writes without logged errors

A real failed save logs an engine error, and the panel logs the failure too; the test runner fails any test that logs
an error, and that rule stays. So the panel does its file work through replaceable callables: `write_file`
(`ResourceSaver.save` with a path), `copy_file`, `rename_file` and `remove_file` (`DirAccess`), and `report_failure`
(`push_error` with the course tool prefix). Tests of the failure paths give the panel a `write_file` that returns an
error at a chosen step after writing part of the file, and a `report_failure` that records its messages, then assert the rollback, the
message shown under the buttons and the recorded report. Nothing is logged because nothing fails in the engine; the
runner still fails these tests on any other error. The default callables are what the editor uses, and every other
test runs with them, writing real files under `user://`.

Alternative: run the failure cases in a separate Godot process and read its output. Rejected: a second runner, slower
and harder to read, for what the replaceable callables test directly.

The new hole is broken on purpose (no tee, no cup, par 0), and the course it joins is saved with it, so the course
tests fail until the hole is drawn. That is the same as a hole painted broken and saved from the tool, which
`course-tool` already allows ("Saving a broken hole"): `hole-format` checks the data that is committed, not every
state while a course is being designed. A starter hole that passes the checks was considered and turned down, so that
a new hole starts blank.

### File names and directories

`course_edit.gd` (static, preloaded like `hole_edit.gd`): `next_file(dir, prefix)` gives `<prefix>NN.tres`, NN the
highest number in use plus one, at least two digits, so a deleted file's number is not reused and existing names keep
sorting. The panel has `holes_dir`, `courses_dir` and `course_list_path`, defaulting to `res://holes/`,
`res://courses/` and `res://courses/course_list.tres`; tests point them at a fresh `user://` folder.

### Loading the course list

The panel gets `course_list: CourseList`. The plugin loads it on the first `_make_visible(true)`, and again each time the
tab opens while there is none, when `ResourceLoader.exists(path)`, so headless runs never read it and a missing file logs nothing. A file that loads as
something other than a `CourseList` is treated the same. In both cases the tree shows "No course list at <path>". A
file that exists but cannot be parsed is not guarded: Godot's loader logs its own errors, which is right for a broken
file the developer has to fix, and the spec promises no silence for it.

Drafts are found when the Add draft menu opens: the `HoleData` files in `holes_dir` that no course in the list
contains (`course_edit.gd`, given the list and the loaded holes).

### Following changes elsewhere

`CourseData` and `CourseList` get setters that call `emit_changed()`, as `HoleData` has; `course_list.gd` becomes
`@tool` so they run in the editor. The tree connects to the list, each course and each hole, and rebuilds on
`changed`, reconnecting as it goes. A rebuild is a few dozen items, so rebuilding on every change is cheap.

### The one-course check

In `tests/test_courses.gd`: a helper that returns one message per hole on two courses or twice on one, with the hole
and course files, used by a test on the shipped list and by a test that builds lists breaking the rule, like
`_left_out`. It stays in the tests, beside the other course-list checks, not in the addon, which the game's rules must
not depend on.

## Risks / Trade-offs

- [Creating a hole also saves the course's unsaved edits] → Stated in the spec. The edits are the developer's own and
  kept, only saved sooner.
- [The tree's `*` duplicates the hole view's unsaved mark] → Both read the same `_unsaved`; the view keeps its mark for
  the hole shown.
- [A hole file deleted in the dock while on a course] → Out of scope; the course check reports the broken reference as
  today.
- [`hole_panel.gd` grows past its current 440 lines] → The tree and the course rules live in their own scripts; the
  panel gains only the edit and save methods.
