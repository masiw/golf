# Scoring Specification

## Purpose
Defines how a round progresses through a course's holes, how each hole's score is counted and named, and the summary shown at the end of the round.

## Requirements

### Requirement: Playing a round
A round SHALL play one course's holes in order, starting with the first. When the game starts, the first round is on the first course. Each hole SHALL start with zero strokes and the ball on the tee. If a hole has several tees, the ball starts on the first one, reading rows top to bottom and each row left to right.

#### Scenario: Starting a round
- **WHEN** a round starts
- **THEN** hole 1 is played, with zero strokes and the ball on its tee

#### Scenario: Starting the game
- **WHEN** the game starts
- **THEN** the round is on the first course, starting at its hole 1

### Requirement: Score names
When a hole is finished, its score SHALL be named by strokes relative to par: one stroke is "Hole in one!" whatever the par; otherwise 3 under is "Albatross!", 2 under "Eagle!", 1 under "Birdie!", level "Par", 1 over "Bogey", 2 over "Double bogey", 3 over "Triple bogey", and anything else the signed difference such as "+4".

#### Scenario: Birdie
- **WHEN** a par 4 is finished in 3 strokes
- **THEN** the score is named "Birdie!"

#### Scenario: Hole in one on a par 3
- **WHEN** a par 3 is finished in 1 stroke
- **THEN** the score is named "Hole in one!", not "Eagle!"

### Requirement: Round score relative to par
The round score SHALL be the total of strokes minus par over the holes finished so far, shown as "E" when level, otherwise with a sign, such as "+2" or "-1". It SHALL be shown during play and after each hole.

#### Scenario: Two holes played
- **WHEN** a par 4 took 5 strokes and a par 3 took 2
- **THEN** the round score is "E"

### Requirement: Hole result and next hole
After a hole is finished the game SHALL show the score name, the strokes taken, the hole's par and the round score, with a button to go on: "Next hole", or "Final score" after the last hole.

#### Scenario: Going to the next hole
- **WHEN** the player presses "Next hole"
- **THEN** the next hole starts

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
