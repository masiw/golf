# Spec Delta

## MODIFIED Requirements

### Requirement: Playing a round
A round SHALL play one course's holes in order, starting with the first. When the game starts, the first round is on the first course. Each hole SHALL start with zero strokes and the ball on the tee. If a hole has several tees, the ball starts on the first one, reading rows top to bottom and each row left to right.

#### Scenario: Starting a round
- **WHEN** a round starts
- **THEN** hole 1 is played, with zero strokes and the ball on its tee

#### Scenario: Starting the game
- **WHEN** the game starts
- **THEN** the round is on the first course, starting at its hole 1

### Requirement: Final score
After the last hole of a course the game SHALL show the course's name, the total strokes and the round score. Only when the course has more than nine holes SHALL it also show the strokes for the first nine holes ("Out") and for the remaining holes ("In"). The button SHALL say "Next course" when another course follows in the course list, and "Play again" after the last course.

#### Scenario: Final score of a nine-hole course
- **WHEN** the last hole of a course of nine holes is finished and the player presses "Final score"
- **THEN** the course's name, the total strokes and the round score are shown, without Out and In

#### Scenario: Final score of an eighteen-hole course
- **WHEN** the last hole of a course of eighteen holes is finished and the player presses "Final score"
- **THEN** the course's name, the total strokes, the round score, and the strokes for Out and In are shown

#### Scenario: Going to the next course
- **WHEN** the player presses "Next course" on the final score
- **THEN** a new round starts on the next course's hole 1 with an empty scorecard

#### Scenario: Playing again
- **WHEN** the player presses "Play again" on the final score of the last course
- **THEN** a new round starts on the first course's hole 1 with an empty scorecard

#### Scenario: Only one course
- **WHEN** the course list has a single course and its final score is shown
- **THEN** the button says "Play again" and starts that course again from hole 1
