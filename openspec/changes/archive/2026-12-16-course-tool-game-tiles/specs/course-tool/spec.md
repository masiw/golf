# Spec Delta

## MODIFIED Requirements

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
