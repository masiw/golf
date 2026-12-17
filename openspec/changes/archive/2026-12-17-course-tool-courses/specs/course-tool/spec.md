# Spec Delta

## ADDED Requirements

### Requirement: Showing the courses
The course tool SHALL show the game's courses in playing order, each with its name and its holes in playing order,
each hole with its number on the course and its name. Choosing a hole there SHALL show it. A hole shown in the tool
SHALL be marked in the list when it is on a course. The list SHALL follow changes made to the courses elsewhere in the
editor.

#### Scenario: Courses in playing order
- **WHEN** the course tool shows the courses
- **THEN** it shows every course of the course list, in its order, by name
- **AND** under each course its holes in order, numbered from 1, with their names

#### Scenario: Choosing a hole
- **WHEN** a hole is chosen in the list of courses
- **THEN** the course tool shows that hole, as if its file had been selected in the editor

#### Scenario: Hole selected in the editor
- **WHEN** a hole on a course is selected in the editor
- **THEN** the course tool shows it and marks it in the list of courses
- **AND** when a draft hole is selected instead, it is shown and no hole is marked

#### Scenario: Courses changed elsewhere
- **GIVEN** the course tool shows the courses
- **WHEN** a course's name or holes change, or a hole's name changes, outside the course tool
- **THEN** the list shows the courses and holes as they are now

#### Scenario: No course list
- **WHEN** there is no course list file, or the file is not a course list
- **THEN** the course tool says so instead of showing courses, and holes can still be selected and edited
- **AND** no error is logged

#### Scenario: Courses in the editor
- **WHEN** the Course tab is opened, holes are chosen in the list and course edits are made
- **THEN** the list sits beside the hole controls, the chosen hole is shown at once, and the list shows each edit
- **AND** this needs a manual check in the editor

### Requirement: Creating a hole in a course
The course tool SHALL create a new hole on a course: a blank hole of the tool's default size, all rough, with par 0
and the name "New hole", in a new hole file that replaces no existing file. The hole SHALL be added at the end of the
course, and the hole file and the course written at once. The new hole SHALL be shown. Creating a hole is not an undo
step.

#### Scenario: New hole on a course
- **WHEN** a hole is created on a course
- **THEN** reading the files again gives a new hole file with every tile rough, every row written out, par 0 and the
  name "New hole"
- **AND** the course file lists that hole after its other holes, which are unchanged
- **AND** no other hole file has changed

#### Scenario: New hole is shown with its problems
- **WHEN** a hole is created on a course
- **THEN** the course tool shows the new hole, with its problems, and neither it nor the course is shown as unsaved

#### Scenario: Course with unsaved edits
- **GIVEN** a course whose holes were moved in the course tool and not saved
- **WHEN** a hole is created on that course
- **THEN** the course file has the moved holes and the new hole, and the course is no longer shown as unsaved

#### Scenario: New hole is broken until drawn
- **WHEN** a hole is created on a course
- **THEN** the course check fails for that hole until it has a tee, a cup with green next to it and a par, as for any
  hole saved broken from the course tool

#### Scenario: Creating a hole fails
- **WHEN** the new hole file or the course cannot be written
- **THEN** the course tool shows the failure, the course and its file have their holes as before, and no new hole
  file is left

#### Scenario: Undo after creating a hole
- **GIVEN** a hole of a course was moved up, and then a hole was created on that course
- **WHEN** an edit is undone
- **THEN** the moved hole goes back to its place, and the new hole stays at the end of the course

### Requirement: Creating a course
The course tool SHALL create a new course with a name given when creating it, which may not be empty. The course SHALL
get one new hole, as created on a course, and SHALL be added at the end of the course list. The course file, the hole
file and the course list SHALL be written at once. Creating a course is not an undo step.

#### Scenario: New course
- **WHEN** a course named "Lakeside" is created
- **THEN** reading the files again gives a new course file, which replaces no existing file, whose course is named
  "Lakeside" and has one new blank hole
- **AND** the course list ends with that course, after the other courses, which are unchanged

#### Scenario: Empty name
- **WHEN** a course is about to be created with an empty name, or one of only spaces
- **THEN** no course is created and no file is written

#### Scenario: Course list with unsaved edits
- **GIVEN** courses were moved in the list in the course tool and not saved
- **WHEN** a course is created
- **THEN** the course list file has the moved courses and the new one, and the list is no longer shown as unsaved

#### Scenario: Creating a course fails
- **WHEN** the new hole file, the new course file or the course list cannot be written
- **THEN** the course tool shows the failure, the course list and its file have their courses as before, and neither a
  new course file nor a new hole file is left

#### Scenario: Undo after creating a course
- **GIVEN** a hole was painted, and then a course was created
- **WHEN** an edit is undone
- **THEN** the painting is undone, and the new course, its hole and their files stay

### Requirement: Editing courses
The course tool SHALL rename a course, move a hole up or down on its course, move a course up or down in the list,
remove a hole from its course, which keeps its file as a draft, and add a draft to the end of a course. Each SHALL be
one undo step that marks the course, or for moving a course the list, unsaved.

#### Scenario: Moving a hole
- **WHEN** the third hole of a course is moved up
- **THEN** it is the second hole, the former second hole is the third, and the course is shown as unsaved

#### Scenario: Moving a course
- **WHEN** the second course is moved up
- **THEN** it is the first course in the list, and the list is shown as unsaved

#### Scenario: Ends of the order
- **WHEN** the first hole of a course or the first course is to be moved up, or the last one down
- **THEN** it cannot be moved

#### Scenario: Renaming a course
- **WHEN** a course is renamed to "Hills"
- **THEN** its name is "Hills" and the course is shown as unsaved
- **AND** a name that is empty, or only spaces, is not taken and the course keeps its name

#### Scenario: Removing a hole
- **WHEN** a hole is removed from a course with more than one hole
- **THEN** the course no longer has it, its other holes keep their order, and its file is unchanged
- **AND** the hole is a draft

#### Scenario: Last hole of a course
- **WHEN** a course has one hole
- **THEN** that hole cannot be removed from it, so a course always keeps a hole

#### Scenario: Adding a draft
- **GIVEN** a hole file that is on no course, and one that is on a course
- **WHEN** a hole is to be added to a course
- **THEN** the draft is offered and the hole on a course is not
- **AND** adding the draft puts it at the end of the course

#### Scenario: Undoing and redoing course edits
- **GIVEN** a course was renamed, a hole moved, a hole removed and a draft added
- **WHEN** the edits are undone one at a time, and then redone
- **THEN** each undo takes back the last edit left, each redo makes the next one again, and each marks its course or
  the list unsaved

### Requirement: Saving courses
The course tool SHALL track which courses, and whether the course list, have unsaved edits made in the tool, and SHALL
save them all with one action, writing each to its own file and clearing their marks. The editor's own save SHALL also
save them, and closing the editor with any of them unsaved SHALL ask first, as for holes.

#### Scenario: Saving the courses
- **GIVEN** a course renamed and two courses moved in the list, none saved
- **WHEN** the courses are saved from the course tool
- **THEN** reading the files again gives the new name and the new order
- **AND** neither the course nor the list is shown as unsaved

#### Scenario: Unsaved mark stays with its course
- **GIVEN** one course has unsaved edits
- **WHEN** another course is edited and saved by creating a hole on it
- **THEN** the first course is still shown as unsaved

#### Scenario: Closing with unsaved courses
- **GIVEN** a course with unsaved edits made in the course tool
- **WHEN** the editor is about to close
- **THEN** the course tool's message names that course's file

#### Scenario: Saving fails
- **GIVEN** a hole or a course with unsaved edits
- **WHEN** saving it fails, even after part of its file was written
- **THEN** the course tool shows the failure, the file is as it was before, and the hole or course is still shown as
  unsaved

#### Scenario: Saving courses with the editor
- **GIVEN** courses and the course list with unsaved edits made in the course tool
- **WHEN** the project is saved in the editor, or the editor is closed
- **THEN** saving writes them to their files, and closing first asks whether to save them
- **AND** this needs a manual check in the editor

## MODIFIED Requirements

### Requirement: Saving holes
Every edit of a hole made in the course tool SHALL mark the hole as unsaved until it is saved. Undoing or redoing an
edit made in the course tool is an edit too, even when it brings the hole back to how it was saved. Saving writes the
hole to its own file and clears the mark. The editor's own save SHALL also save every unsaved hole, and closing the
editor with unsaved holes SHALL ask first. A hole that is not a file of its own can be edited but not saved by the tool.

#### Scenario: Edits mark the hole unsaved
- **WHEN** a tile is painted, a row or column is added or removed, or par is changed in the course tool
- **THEN** the course tool shows the hole as unsaved

#### Scenario: Undo and redo mark the hole unsaved
- **GIVEN** a hole was edited in the course tool and then saved
- **WHEN** that edit is undone, or undone and redone
- **THEN** the course tool shows the hole as unsaved

#### Scenario: Saving a hole
- **GIVEN** a hole with unsaved edits that has a file of its own
- **WHEN** it is saved from the course tool
- **THEN** reading its file again gives the edited tiles and par
- **AND** the hole is no longer shown as unsaved

#### Scenario: Unsaved mark stays with its hole
- **GIVEN** a hole with unsaved edits
- **WHEN** another hole is shown and then the first one again
- **THEN** the first hole is still shown as unsaved and the other one is not

#### Scenario: Hole without a file of its own
- **WHEN** a hole that is not a file of its own is shown
- **THEN** it can be edited, but the course tool does not offer to save it

#### Scenario: Saving with the editor
- **GIVEN** holes with unsaved edits made in the course tool
- **WHEN** the project is saved in the editor, or the editor is closed
- **THEN** saving writes those holes to their files, and closing first asks whether to save them
- **AND** this needs a manual check in the editor

#### Scenario: Unfinished stroke counts as unsaved
- **GIVEN** a hole with no unsaved edits
- **WHEN** a stroke has changed a cell and the button is still held
- **THEN** the course tool shows the hole as unsaved, and closing the editor would ask to save it

#### Scenario: Closing after saving in the course tool
- **GIVEN** holes edited in the course tool, and every one of them saved with the course tool's Save
- **AND** no edit was undone past the last save of the project in the editor and then followed by a new edit
- **WHEN** the editor is closed, with no other unsaved changes
- **THEN** it closes without asking to save
- **AND** this needs a manual check in the editor

#### Scenario: Editing after undoing past the editor's save
- **GIVEN** a hole was edited in the course tool, the project saved in the editor, that edit undone and a new edit made
- **WHEN** the hole is saved with the course tool's Save and the editor is closed
- **THEN** the editor asks whether to save modified resources, as its history can no longer return to its last save
- **AND** saving there closes the editor and loses no edit
- **AND** this needs a manual check in the editor

### Requirement: Undoing and redoing edits
Every edit of a hole or a course made in the course tool SHALL be a step in the editor's undo history, which the
editor's undo and redo take back and make again. Creating a hole or a course is no step. A paint stroke, from pressing
to releasing, SHALL be one step, as SHALL each added or removed row or column, each par chosen and each course edit.
An edit that changes nothing SHALL add no step. The steps SHALL go into one history for every hole and course,
whichever scene is open.

#### Scenario: Undoing a stroke
- **GIVEN** a stroke has painted several cells of a hole
- **WHEN** the edit is undone once
- **THEN** every cell of the stroke has the type it had before the stroke, and no other cell changed

#### Scenario: Redoing a stroke
- **GIVEN** a stroke was painted and then undone
- **WHEN** the edit is redone
- **THEN** the cells show the stroke again

#### Scenario: Undoing a resize
- **GIVEN** a row was added at the top of a hole
- **WHEN** the edit is undone
- **THEN** the hole has its rows as before the row was added

#### Scenario: Undoing par
- **GIVEN** par 5 was chosen for a hole with par 4
- **WHEN** the edit is undone
- **THEN** the hole's par is 4 and the course tool shows par 4

#### Scenario: Several edits undo in reverse order
- **GIVEN** a stroke was painted, then a column added, then par changed
- **WHEN** the edits are undone one at a time
- **THEN** par goes back first, then the column, then the stroke

#### Scenario: Edit that changes nothing
- **WHEN** a cell is painted with the type it already has, or the hole's own par is chosen
- **THEN** no undo step is added

#### Scenario: Undoing a hole that is not shown
- **GIVEN** a hole was edited and another hole is now shown
- **WHEN** the edit is undone
- **THEN** the first hole goes back as before the edit, and the hole shown does not change

#### Scenario: Course edits in the same history
- **GIVEN** a hole was painted, and then a hole of a course was moved
- **WHEN** the edits are undone one at a time
- **THEN** the move goes back first, then the painting

#### Scenario: Undo and redo in the editor
- **WHEN** tiles are painted, a row is added and par is changed in the Course tab, then the editor's undo and redo are
  used, whether or not a scene is open and also for a hole that is not a file of its own
- **THEN** each edit is undone and redone in one step, the Course tab shows the hole as it is after each step, and no
  error is logged
- **AND** this needs a manual check in the editor
