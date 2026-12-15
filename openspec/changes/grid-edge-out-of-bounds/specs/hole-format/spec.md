## MODIFIED Requirements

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
