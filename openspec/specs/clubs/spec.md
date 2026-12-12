# Clubs Specification

## Purpose
Defines the player's clubs, how far each one hits from each lie, which clubs can be used where, and which club the game picks for the player.

Exact ranges, lie multipliers and swing speeds are balance values kept in the club tables in code. This spec states only the relationships between them that must hold.

## Requirements

### Requirement: Club set
The player SHALL have five clubs: Driver, Wood, Iron, Wedge and Putter. Each club has a base range in tiles. From the tee the driver SHALL reach farthest, then the wood, then the iron, then the wedge.

#### Scenario: Ranges from the tee
- **WHEN** the ball is on the tee
- **THEN** the driver reaches farther than the wood, the wood farther than the iron, and the iron farther than the wedge

### Requirement: Reach depends on the lie
A club's reach SHALL be its base range multiplied by a multiplier for the lie (the tile the ball sits on). A multiplier of 0 SHALL mean the club cannot be used from that lie. Distances are measured in tiles, centre to centre.

#### Scenario: Worse lies reduce reach
- **WHEN** any club other than the putter is used from fairway, rough and deep rough
- **THEN** its reach from rough is shorter than from fairway, and from deep rough shorter than from rough

#### Scenario: Multiplier of zero
- **WHEN** a lie's multiplier for a club is 0
- **THEN** that club's reach from that lie is 0 and the club cannot be used there

### Requirement: Putter only on and around the green
The putter SHALL be usable only from the green and the fringe, and on the green the putter SHALL be the only usable club.

#### Scenario: Putting from the fringe
- **WHEN** the ball is on the fringe
- **THEN** the putter is usable, and so are the other clubs

#### Scenario: On the green
- **WHEN** the ball is on the green
- **THEN** only the putter is usable

#### Scenario: Putter off the green
- **WHEN** the ball is on the tee, fairway, rough, deep rough or bunker
- **THEN** the putter is not usable

### Requirement: Every playable lie has a club
From every tile a ball can rest on (tee, fairway, rough, deep rough, fringe, green and bunker) at least one club SHALL be usable. No club SHALL be usable from out of bounds, water, trees or the cup.

#### Scenario: Bunker
- **WHEN** the ball is in a bunker
- **THEN** at least one club can be used

### Requirement: Club suggestion
When the player is about to take a shot, the game SHALL select the usable club with the shortest reach that still reaches the cup. If no club reaches the cup, it SHALL select the usable club with the longest reach.

#### Scenario: A club reaches
- **WHEN** the ball is on the fairway 3 tiles from the cup
- **THEN** the wedge is selected

#### Scenario: No club reaches
- **WHEN** the ball is in deep rough and the cup is out of reach of every club
- **THEN** the club with the longest reach from deep rough is selected (currently the iron, not the driver)

### Requirement: Harder lies make the swing faster
The aiming beam and power bar SHALL move faster when the ball is in rough, deep rough or a bunker than from any other lie, which makes the swing harder.

#### Scenario: Swinging from rough
- **WHEN** the player swings from rough
- **THEN** the beam and bar move faster than from the fairway
