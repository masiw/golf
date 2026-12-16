## ADDED Requirements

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

## MODIFIED Requirements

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
