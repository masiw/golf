# Spec Delta

## ADDED Requirements

### Requirement: Undoing and redoing edits
Every edit made in the course tool SHALL be a step in the editor's undo history, which the editor's undo and redo take
back and make again. A paint stroke, from pressing to releasing, SHALL be one step, as SHALL each added or removed row
or column and each par chosen. An edit that changes nothing SHALL add no step. The steps SHALL go into the same history
for every hole, whichever scene is open.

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

#### Scenario: Undo and redo in the editor
- **WHEN** tiles are painted, a row is added and par is changed in the Course tab, then the editor's undo and redo are
  used, whether or not a scene is open and also for a hole that is not a file of its own
- **THEN** each edit is undone and redone in one step, the Course tab shows the hole as it is after each step, and no
  error is logged
- **AND** this needs a manual check in the editor

## MODIFIED Requirements

### Requirement: Saving holes
Every edit made in the course tool SHALL mark the hole as unsaved until it is saved. Undoing or redoing an edit made in
the course tool is an edit too, even when it brings the hole back to how it was saved. Saving writes the hole to its own
file and clears the mark. The editor's own save SHALL also save every unsaved hole, and closing the editor with unsaved
holes SHALL ask first. A hole that is not a file of its own can be edited but not saved by the tool.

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
