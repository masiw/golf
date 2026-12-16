# Course Tool Specification

## Purpose

The course tool is the developer's course design tool in the Godot editor. It shows and edits the holes the game plays,
and in later changes its courses. It is a developer tool and never ships with the game.

## Requirements

### Requirement: The course tool never ships
Every export preset of the project SHALL leave the course tool out, so no exported build of the game contains it.

#### Scenario: Export presets leave the tool out
- **WHEN** the export presets of the project are read
- **THEN** every preset excludes the course tool's files
- **AND** the check fails and names any preset that does not

### Requirement: The course tool is part of the editor
The project SHALL enable the course tool, so it is there when the project is opened in the Godot editor, as a tab
next to the editor's 2D, 3D and Script tabs.

#### Scenario: Opening the project
- **WHEN** the project is opened in the Godot editor
- **THEN** a "Course" tab is shown next to 2D, 3D and Script
- **AND** this needs a manual check in the editor

### Requirement: Selecting a hole shows it
When a hole file is selected or opened in the editor, the course tool SHALL show that hole: its name, its
width and height in tiles, and its grid as the game draws it: each tile drawn as the game draws a tile of that type, so
every tile type the game tells apart can be told apart in the tool, with the game's grid lines between the tiles.

#### Scenario: Showing a hole
- **WHEN** a hole is shown in the course tool
- **THEN** it shows the hole's name and its width and height
- **AND** it shows one cell per tile, in the hole's rows and columns, each showing that tile's type

#### Scenario: Tiles drawn as in the game
- **WHEN** a hole with every tile type is shown in the course tool and played in the game
- **THEN** each tile in the course tool looks as it does in the game, apart from its size
- **AND** a cup can be told apart from green, trees from rough, and a tee from green and fringe
- **AND** grid lines separate the cells, as in the game
- **AND** this needs a manual check in the editor

#### Scenario: Selecting a hole file in the editor
- **WHEN** a hole file is selected or opened in the editor
- **THEN** the course tool shows that hole
- **AND** this needs a manual check in the editor

#### Scenario: Selecting something that is not a hole
- **GIVEN** the course tool shows a hole
- **WHEN** something that is not a hole is selected in the editor, such as a scene, a course or a script
- **THEN** the course tool keeps showing the same hole
- **AND** this needs a manual check in the editor

### Requirement: The view follows changes to the hole
When the shown hole changes elsewhere in the editor, such as its name or rows in the inspector, or its file being
reloaded, the course tool SHALL show the hole as it is now, without the hole being selected again.

#### Scenario: Hole changed while shown
- **GIVEN** the course tool shows a hole
- **WHEN** the hole's name or rows change
- **THEN** the course tool shows the new name, size and tiles

#### Scenario: Hole changed in the editor
- **GIVEN** the course tool shows a hole
- **WHEN** the hole's name is changed in the inspector, or its file is changed outside the editor and the editor
  reloads it
- **THEN** the course tool shows the hole as it is now, without the hole being selected again
- **AND** this needs a manual check in the editor

### Requirement: Broken holes can be shown
The course tool SHALL show a hole that breaks the hole format as far as it can, without logging errors, so it can be
found and fixed.

#### Scenario: Rows of different widths
- **WHEN** a hole whose rows have different widths is shown
- **THEN** each row shows its own tiles, and cells past the end of a shorter row stay empty
- **AND** the width shown is that of the widest row
- **AND** no error is logged

#### Scenario: Unknown character
- **WHEN** a hole with a character that is not a known tile type is shown
- **THEN** that cell is shown in a colour that no tile type uses
- **AND** no error is logged

#### Scenario: No rows
- **WHEN** a hole with no rows is shown
- **THEN** its name and a size of 0 by 0 are shown, with no cells
- **AND** no error is logged

### Requirement: Painting tiles
The course tool SHALL offer every tile type to paint with, one selected at a time. Pressing on a cell paints it with the
selected type; moving while pressed paints every cell between the cells the pointer passes, so a stroke leaves no gaps.
Only cells that have a tile can be painted.

#### Scenario: Every tile type can be selected
- **WHEN** the course tool shows a hole
- **THEN** every tile type can be selected for painting, and one is selected

#### Scenario: Painting one cell
- **GIVEN** fairway is selected
- **WHEN** a rough cell is pressed and released
- **THEN** that cell is fairway and every other cell is unchanged

#### Scenario: Painting a stroke
- **GIVEN** bunker is selected
- **WHEN** the pointer is pressed on one cell and moved while pressed to a cell several cells away in one step
- **THEN** both cells and every cell on the line between them are bunker
- **AND** no other cell changes

#### Scenario: Moving without pressing
- **WHEN** the pointer moves over cells without being pressed
- **THEN** no cell changes

#### Scenario: Pressing outside the grid
- **WHEN** the pointer is pressed outside the grid, or on a cell past the end of a short row
- **THEN** no cell changes and no error is logged

#### Scenario: Painting over an unknown character
- **WHEN** a cell with a character that is not a tile type is painted with green
- **THEN** that cell is green

#### Scenario: Painting with the type a cell already has
- **WHEN** a cell is painted with the type it already has
- **THEN** the hole is not changed and not marked unsaved

#### Scenario: Painting by hand
- **WHEN** tiles are painted with the mouse in the editor, by clicking and by dragging fast across the grid
- **THEN** the painted cells show their new tiles at once, with no gaps along the stroke
- **AND** this needs a manual check in the editor

### Requirement: Resizing the grid
The course tool SHALL add or remove one row at the top or bottom, and one column at the left or right. New tiles are
rough. Every other tile keeps its place relative to the others. A hole SHALL stay at least one tile wide and high, and
no larger than the tool's maximum size.

#### Scenario: Adding a row at the top
- **WHEN** a row is added at the top of a hole
- **THEN** the hole is one row taller, its new first row is all rough and as wide as the hole
- **AND** every other row is unchanged, one row lower

#### Scenario: Removing a row at the bottom
- **WHEN** a row is removed at the bottom of a hole with more than one row
- **THEN** the hole is one row shorter and its other rows are unchanged

#### Scenario: Adding and removing columns
- **WHEN** a column is added at the left or right of a hole, or removed there
- **THEN** every row is one tile longer or shorter at that side, a new tile being rough
- **AND** every other tile keeps its place relative to the others

#### Scenario: Columns even out rows of different widths
- **GIVEN** a hole whose rows have different widths
- **WHEN** a column is added or removed
- **THEN** each row shorter than the widest row is first filled with rough at its end, up to the widest row's width
- **AND** then every row gets one tile more, or one tile less, at the side where the column was added or removed

#### Scenario: Smallest size
- **WHEN** the hole has one row, or one column
- **THEN** that row, or that column, cannot be removed

#### Scenario: Largest size
- **WHEN** the hole is as tall, or as wide, as the tool's maximum
- **THEN** no row, or no column, can be added

#### Scenario: Hole with no rows
- **WHEN** a row or a column is added to a hole with no rows
- **THEN** the hole is one rough tile

### Requirement: Setting par
The course tool SHALL show the hole's par and SHALL set it to 3, 4 or 5 when one of those is chosen. A par outside that
range, as read from the hole's file, is shown as it is and stays until another par is chosen.

#### Scenario: Choosing par
- **WHEN** par 5 is chosen for a hole with par 4
- **THEN** the hole's par is 5 and the hole is marked unsaved

#### Scenario: Par outside the range
- **WHEN** a hole whose par is 0 is shown
- **THEN** the course tool shows par 0, none of 3, 4 and 5 is chosen, and the hole's par stays 0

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

### Requirement: Showing the hole's problems
The course tool SHALL show the hole-format problems of the hole it shows: every problem the course check of
`hole-format` reports for that hole, as it is now, and no other. The problems SHALL be up to date after every edit in
the course tool, also while a stroke is held, after undo and redo, and when the hole changes elsewhere in the editor. A
hole with no problems SHALL be shown as passing the checks.

#### Scenario: Valid hole
- **WHEN** a hole that meets every hole-format rule is shown
- **THEN** no problem is shown and the course tool shows that the hole passes the checks

#### Scenario: Broken hole
- **WHEN** a hole with no tee, two cups and par 0 is shown
- **THEN** the course tool shows each of those problems, as the course check names them
- **AND** it does not show that the hole passes the checks

#### Scenario: Same problems as the course check
- **WHEN** a hole that breaks each hole-format rule in turn is shown, and each hole of every course
- **THEN** the problems shown are exactly those the course check reports for that hole, in the same order

#### Scenario: Painting fixes a problem
- **GIVEN** a hole whose only problem is that it has no tee
- **WHEN** a cell is painted as a tee and the button is still held
- **THEN** the course tool shows that the hole passes the checks

#### Scenario: Undo brings a problem back
- **GIVEN** a hole with no tee was given a tee by painting it
- **WHEN** the edit is undone
- **THEN** the course tool shows the missing tee again

#### Scenario: Resizing and par change the problems
- **WHEN** a column is added to a hole whose rows have different widths, or par 4 is chosen for a hole with par 0
- **THEN** the problem with the row widths, or with par, is no longer shown

#### Scenario: Hole changed elsewhere
- **GIVEN** the course tool shows a valid hole
- **WHEN** the hole's rows change outside the course tool so that it has no cup
- **THEN** the course tool shows the missing cup

#### Scenario: Saving a broken hole
- **GIVEN** a broken hole with unsaved edits that has a file of its own
- **WHEN** it is saved from the course tool
- **THEN** it is saved as any other hole, and its problems are still shown

#### Scenario: Problems in the editor
- **WHEN** a hole is edited in the Course tab until it breaks a rule, and then fixed
- **THEN** the problems can be read next to the other controls, and they change at once with each edit
- **AND** this needs a manual check in the editor
