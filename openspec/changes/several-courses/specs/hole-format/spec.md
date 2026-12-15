# Spec Delta

## MODIFIED Requirements

### Requirement: Every hole on a course is valid
Every hole on a course SHALL have rows of equal width, use only the characters listed above, have a border made only of out-of-bounds tiles, at least one tee, exactly one cup with a green tile directly left, right, above or below it, and a par of 3, 4 or 5. A course SHALL contain at least one hole. The test suite checks every hole of every course in the course list against these rules.

#### Scenario: Valid hole
- **WHEN** a hole meets all the rules
- **THEN** the course check passes for it

#### Scenario: Broken hole
- **WHEN** a hole has rows of different widths, an unknown character, a non-`X` border tile, no tee, no cup or two cups, a cup with no green next to it, or a par outside 3 to 5
- **THEN** the course check fails and names the hole and the broken rule

#### Scenario: Cup only diagonally next to green
- **WHEN** the only green tiles next to the cup touch it diagonally
- **THEN** the course check fails

## ADDED Requirements

### Requirement: Courses are listed in playing order
The game's courses SHALL form one ordered list with at least one course. Each course SHALL have a name that is not empty. Every course in the game's data SHALL be in the list, so none is left out by mistake.

#### Scenario: Shipped course list
- **WHEN** the course check runs on the game's data
- **THEN** the list has at least one course, and each course has a name

#### Scenario: Course left out of the list
- **WHEN** a course exists in the game's data but is not in the course list
- **THEN** the course check fails and names that course
