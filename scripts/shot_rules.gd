class_name ShotRules
extends RefCounted
## The rules for one shot: which tiles can be targeted, the tiles the ball crosses,
## and where it ends up (trees, cup, water, out of bounds).
## Static functions in tile units, so they can be tested without the scene.
## Behaviour is specified in openspec/specs/aiming-and-swing and openspec/specs/shot-resolution.

enum Target { OK, BALL_TILE, TREES, OUT_OF_RANGE }
enum Outcome { REST, HOLED, WATER, OUT_OF_BOUNDS }

## Slack on the reach check when tapping a target, so a tile at exactly full reach isn't lost to float error.
const REACH_TOLERANCE := 0.01
## Step along the ball's line when collecting the tiles it crosses, in tiles.
const PATH_STEP := 0.05


## Where a shot went and where the next one is played from.
class Result extends RefCounted:
	## The point the ball was hit towards, in tiles. May be off the grid.
	var end := Vector2.ZERO
	## Tiles the ball crossed in order, excluding the tile it was hit from.
	var path: Array[Vector2i] = []
	## Tile the ball came to rest on. May be off the grid.
	var landing := Vector2i.ZERO
	var hit_trees := false
	var outcome := Outcome.REST
	## Penalty strokes on top of the shot itself.
	var penalty := 0
	## Tile the next shot is played from: the landing tile, or the drop or replay spot after a penalty.
	var next_cell := Vector2i.ZERO


## Distance between two tiles, centre to centre.
static func distance(from: Vector2i, to: Vector2i) -> float:
	return Vector2(from).distance_to(Vector2(to))


static func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell) + Vector2(0.5, 0.5)


## Whether `cell` can be the target of a shot from `ball_cell` with a club that reaches `reach` tiles.
static func check_target(hole: HoleData, ball_cell: Vector2i, cell: Vector2i, reach: float) -> Target:
	if cell == ball_cell:
		return Target.BALL_TILE
	if hole.get_tile(cell) == TileKind.Type.TREES:
		return Target.TREES
	if distance(ball_cell, cell) > reach + REACH_TOLERANCE:
		return Target.OUT_OF_RANGE
	return Target.OK


## Plays a shot hit from the centre of `ball_cell` in direction `angle` (radians) for `power` tiles.
static func resolve(hole: HoleData, ball_cell: Vector2i, angle: float, power: float) -> Result:
	var result := Result.new()
	var start := cell_center(ball_cell)
	result.end = start + Vector2.from_angle(angle) * power
	result.path = cells_on_path(start, result.end, ball_cell)

	# Trees stop the ball on the last tile before them.
	result.landing = ball_cell
	for cell in result.path:
		if hole.is_inside(cell) and hole.get_tile(cell) == TileKind.Type.TREES:
			result.hit_trees = true
			break
		result.landing = cell

	result.next_cell = result.landing
	match hole.get_tile(result.landing):
		TileKind.Type.HOLE:
			result.outcome = Outcome.HOLED
		TileKind.Type.WATER:
			result.outcome = Outcome.WATER
			result.penalty = 1
			result.next_cell = water_drop_cell(hole, ball_cell, result.path, result.landing)
		TileKind.Type.OUT_OF_BOUNDS:
			result.outcome = Outcome.OUT_OF_BOUNDS
			result.penalty = 1
			result.next_cell = ball_cell
	return result


## The last playable tile the ball crossed before landing in the water
## (golf rule 17: drop where the ball last crossed into the penalty area).
## Falls back to `ball_cell`, where the shot was played from, if there is none.
static func water_drop_cell(hole: HoleData, ball_cell: Vector2i, path: Array[Vector2i], landing: Vector2i) -> Vector2i:
	var drop := ball_cell
	for cell in path:
		if cell == landing:
			break
		if hole.is_inside(cell) and TileKind.is_playable(hole.get_tile(cell)):
			drop = cell
	return drop


## Every tile the straight line from `start` to `end` passes through, in order, excluding `ball_cell`.
static func cells_on_path(start: Vector2, end: Vector2, ball_cell: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var steps := maxi(1, ceili(start.distance_to(end) / PATH_STEP))
	for i in range(1, steps + 1):
		var cell := Vector2i(start.lerp(end, float(i) / steps).floor())
		if cell != ball_cell and (cells.is_empty() or cells.back() != cell):
			cells.append(cell)
	return cells
