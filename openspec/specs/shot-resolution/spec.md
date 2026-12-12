# Shot Resolution Specification

## Purpose
Defines what happens after the ball is hit: its path, what stops it, the hazards and penalties, and where the next shot is played from.

## Requirements

### Requirement: Each shot counts a stroke
Every shot SHALL add one stroke to the hole's score, wherever the ball ends up.

#### Scenario: Shot blocked at once
- **WHEN** a shot is stopped by trees on the very first tile
- **THEN** the stroke still counts

### Requirement: Straight-line flight
The ball SHALL travel in a straight line from the centre of its tile, in the locked direction, for the chosen distance, and come to rest on the tile containing the end point. Tiles the ball only flies over have no effect, except trees.

#### Scenario: Flying over water
- **WHEN** the ball's path crosses water and ends on fairway
- **THEN** the ball rests on the fairway with no penalty

### Requirement: Trees stop the ball
If the ball's path reaches a tree tile, the ball SHALL stop on the last tile it crossed before the trees, and the player SHALL be told it was blocked by the trees. If the trees are on the first tile of the path, the ball SHALL stay where it was.

#### Scenario: Trees partway
- **WHEN** the path crosses fairway, then rough, then reaches trees
- **THEN** the ball rests on the rough tile

#### Scenario: Trees on the first tile
- **WHEN** the first tile on the path is trees
- **THEN** the ball stays on its tile

### Requirement: Holing out
The hole SHALL be finished when the ball comes to rest on the cup tile. A ball that only flies over the cup SHALL not finish the hole.

#### Scenario: Ball stops on the cup
- **WHEN** the shot's end point is on the cup tile
- **THEN** the hole is finished

#### Scenario: Ball flies over the cup
- **WHEN** the path crosses the cup tile and ends on the green beyond it
- **THEN** the ball rests on the green and the hole continues

### Requirement: Water penalty
If the ball comes to rest in water, the player SHALL get one penalty stroke and the ball SHALL be dropped on the last playable tile (not water, trees, out of bounds or the cup) it crossed before the tile where it landed. If there is no such tile, the ball SHALL be dropped back where the shot was played from.

#### Scenario: Dry tile before the water
- **WHEN** the path crosses fairway, then rough, then lands in water
- **THEN** the score goes up by the stroke plus one penalty stroke and the ball is dropped on the rough tile

#### Scenario: Water straight away
- **WHEN** every tile on the path up to the landing tile is water
- **THEN** the ball is dropped back where the shot was played from, with one penalty stroke

### Requirement: Out of bounds penalty
If the ball comes to rest on an out-of-bounds tile or outside the grid, the player SHALL get one penalty stroke and replay from where the shot was played.

#### Scenario: Off the grid
- **WHEN** the shot's end point is outside the grid
- **THEN** the score goes up by the stroke plus one penalty stroke and the ball goes back to where the shot was played from

### Requirement: Next shot from the landing tile
In every other case the ball SHALL rest on the landing tile, and the next shot SHALL be played from there with that tile as the lie.

#### Scenario: Landing in a bunker
- **WHEN** the ball comes to rest in a bunker
- **THEN** the next shot is played from the bunker, with the bunker's reach and swing speed
