# Aiming and Swing Specification

## Purpose
Defines how the player chooses a target and a club, and the two-step swing (direction, then power) that decides where a shot goes.

The width of the beam's sweep and the speed of the beam and bar are balance values kept in code.

## Requirements

### Requirement: Choosing a target
While aiming, the player SHALL be able to tap any tile within the selected club's reach as the target, except trees and the tile the ball is on. Reach is measured from the ball's tile to the target tile, centre to centre.

#### Scenario: Tile in reach
- **WHEN** the player taps a tile within reach
- **THEN** it becomes the target and the player is told to press Swing

#### Scenario: Tile out of reach
- **WHEN** the player taps a tile beyond the club's reach
- **THEN** the target does not change and the player is told the tile is out of range for that club

#### Scenario: Trees
- **WHEN** the player taps a tree tile
- **THEN** the target does not change and the player is told they can't aim into the trees

#### Scenario: Hazard as target
- **WHEN** the player taps a water, bunker or out-of-bounds tile within reach
- **THEN** it becomes the target

### Requirement: Changing club
While aiming, the player SHALL be able to select any club usable from the current lie. Clubs that are not usable SHALL be disabled, and no club can be changed outside aiming. If the target is beyond the newly selected club's reach, the target SHALL be cleared.

#### Scenario: Target falls out of reach
- **WHEN** the player has a target 7 tiles away and switches to a club that reaches 6
- **THEN** the target is cleared and the player is asked to pick a tile

### Requirement: Swing needs a target
Pressing Swing without a target SHALL not start a swing; the player SHALL be asked to tap a tile.

#### Scenario: No target
- **WHEN** the player presses Swing before choosing a target
- **THEN** no swing starts

### Requirement: Direction step
After Swing is pressed, a beam SHALL sweep back and forth across a fixed arc centred on the direction of the target. Pressing again SHALL lock the shot's direction where the beam is at that moment.

#### Scenario: Locking the direction
- **WHEN** the player presses while the beam points away from the target
- **THEN** the shot will travel in the beam's direction, not straight at the target

### Requirement: Power step
After the direction is locked, a power bar SHALL move repeatedly from zero up to the club's full reach and back. Pressing again SHALL set the shot's distance to the bar's value at that moment and take the shot. The distance MAY be shorter or longer than the distance to the target.

#### Scenario: Overhitting
- **WHEN** the player presses while the bar is beyond the target distance
- **THEN** the shot travels the bar's distance and goes past the target

### Requirement: No input during flight
While the ball is in flight, and after the hole is finished, the player SHALL not be able to aim, change club or swing.

#### Scenario: Tapping during flight
- **WHEN** the player taps a tile while the ball is flying
- **THEN** nothing happens
