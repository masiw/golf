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
When a hole file is selected or opened in the editor, the course tool SHALL show that hole, read-only: its name, its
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
found and fixed. It does not report what is wrong; that is a later change.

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
