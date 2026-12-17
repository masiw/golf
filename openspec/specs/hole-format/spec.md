# Hole Format Specification

## Purpose
Defines how a hole is described as a grid of tiles and the rules every hole on a course must meet, so holes can be written by hand and checked automatically.

## Requirements

### Requirement: Holes are tile grids
A hole SHALL be a grid of tiles written as rows of characters, top row first, one character per tile: `X` out of bounds, `E` tee, `F` fairway, `R` rough, `D` deep rough, `C` fringe, `G` green, `H` hole (the cup), `B` bunker, `W` water, `T` trees. Positions are column and row, counted from 0 at the top left.

#### Scenario: Reading a tile
- **GIVEN** a hole whose rows are `EF` and `GH`
- **WHEN** the tile at column 1, row 0 is read
- **THEN** it is fairway
- **AND** the tile at column 0, row 1 is green

### Requirement: Outside the grid is out of bounds
Any position outside the grid SHALL be treated as out of bounds.

#### Scenario: Position past the edge
- **WHEN** a position left of the first column, right of the last column, above the first row or below the last row is read
- **THEN** it is out of bounds

### Requirement: Every hole on a course is valid
Every hole on a course SHALL have rows of equal width, use only the characters listed above, at least one tee, exactly one cup with a green tile directly left, right, above or below it, and a par of 3, 4 or 5. Any tile MAY be on the grid edge: the edge itself is the course boundary, and out-of-bounds tiles MAY be used anywhere in a hole. A course SHALL contain at least one hole. The test suite checks every hole of every course in the course list against these rules.

#### Scenario: Valid hole
- **WHEN** a hole meets all the rules
- **THEN** the course check passes for it

#### Scenario: Playable tiles on the edge
- **WHEN** a hole meets all the rules and has tee, fairway, green and cup tiles on its edge, with no out-of-bounds tile anywhere
- **THEN** the course check passes for it

#### Scenario: Broken hole
- **WHEN** a hole has rows of different widths, an unknown character, no tee, no cup or two cups, a cup with no green next to it, or a par outside 3 to 5
- **THEN** the course check fails and names the hole and the broken rule

#### Scenario: Cup only diagonally next to green
- **WHEN** the only green tiles next to the cup touch it diagonally
- **THEN** the course check fails

### Requirement: Courses are listed in playing order
The game's courses SHALL form one ordered list with at least one course. Each course SHALL have a name that is not empty. Every course in the game's data SHALL be in the list, so none is left out by mistake.

#### Scenario: Shipped course list
- **WHEN** the course check runs on the game's data
- **THEN** the list has at least one course, and each course has a name

#### Scenario: Course left out of the list
- **WHEN** a course exists in the game's data but is not in the course list
- **THEN** the course check fails and names that course

### Requirement: A hole is on one course
Each hole SHALL be on at most one course of the course list, and at most once on it. A hole on no course is a draft:
it is allowed, and the game does not play it. The test suite checks the course list against this rule.

#### Scenario: Shipped courses
- **WHEN** the course check runs on the game's data
- **THEN** no hole is on two courses, and none is twice on one course

#### Scenario: Hole on two courses
- **WHEN** a hole is on two courses of the course list
- **THEN** the course check fails and names the hole and both courses

#### Scenario: Hole twice on a course
- **WHEN** a hole is twice on one course
- **THEN** the course check fails and names the hole and the course

#### Scenario: Draft hole
- **WHEN** a hole file is on no course
- **THEN** the course check does not fail because of it
