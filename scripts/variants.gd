class_name Variants
extends RefCounted
## Swing variants for the developer to try out (#106). Players never see them: only debug builds offer them.
## Every option starts at 0, the game as specified. Then shots, targets and swing speeds are exactly those of
## ShotRules and Clubs; the variants only change them once an option is switched on.

const CUP_RADIUS: Array[float] = [0.0, 0.3, 0.2] ## In tiles. 0: the whole cup tile counts.
const CUP_NAMES: Array[String] = ["whole tile", "medium", "small"]

## Swing speed per club (Driver, Wood, Iron, Wedge, Putter), on top of the lie's.
const CLUB_SPEED: Array[Array] = [
	[1.0, 1.0, 1.0, 1.0, 1.0],
	[1.6, 1.4, 1.25, 1.1, 1.0],
	[2.4, 2.0, 1.6, 1.25, 1.0],
]
const SPEED_NAMES: Array[String] = ["same for all", "a bit faster when longer", "much faster when longer"]

## How far the ball runs on after landing, as a share of the carry, per club.
const ROLL: Array[Array] = [
	[0.0, 0.0, 0.0, 0.0, 0.0],
	[0.15, 0.12, 0.08, 0.03, 0.0],
	[0.3, 0.24, 0.16, 0.06, 0.0],
]
const ROLL_NAMES: Array[String] = ["none", "short", "long"]
## How much of the roll the tile the ball lands on allows. Tiles not listed stop it at once.
const ROLL_SURFACE := {
	TileKind.Type.TEE: 1.0,
	TileKind.Type.FAIRWAY: 1.0,
	TileKind.Type.FRINGE: 1.0,
	TileKind.Type.GREEN: 1.0,
	TileKind.Type.HOLE: 1.0,
	TileKind.Type.ROUGH: 0.4,
	TileKind.Type.DEEP_ROUGH: 0.1,
}
## A rolling ball stops on the first of these it reaches.
const ROLL_STOPS: Array[TileKind.Type] = [TileKind.Type.WATER, TileKind.Type.BUNKER, TileKind.Type.OUT_OF_BOUNDS]

## Standard deviation of the random error: radians of direction, and share of the distance.
const SCATTER: Array[float] = [0.0, 0.04, 0.08]
const SCATTER_NAMES: Array[String] = ["none", "a little", "a lot"]

var cup := 0
var speed := 0
var roll := 0
var scatter := 0
## Random numbers for the scatter. Seed it for repeatable shots.
var rng := RandomNumberGenerator.new()


## Rows with any of these keep their shape when a hole is stretched: tee, fringe, green, cup.
const KEEP_ROW := "ECGH"


## A shot's result, plus the exact points needed to show and replay it.
class Shot extends ShotRules.Result:
	## Where the ball comes down, before any roll.
	var carry_end := Vector2.ZERO
	## Where the ball stops. The centre of its tile unless the cup is smaller than the tile.
	var rest := Vector2.ZERO


## `list` with one more course for trying the variants on longer holes: every hole of every course, about a third
## longer (see `stretch`). Made when the game starts and never saved, so the course list itself is unchanged.
static func with_stretched_course(list: CourseList) -> CourseList:
	var stretched := CourseData.new()
	stretched.course_name = "Stretched (test)"
	for course in list.courses:
		for hole in course.holes:
			stretched.holes.append(stretch(hole))
	var out := CourseList.new()
	out.courses = list.courses.duplicate()
	out.courses.append(stretched)
	return out


## A copy of `hole` about a third longer: rows spread evenly over the hole appear twice, so hazards grow with it.
## Rows with the tee, fringe, green or cup keep their shape; when every row has one of them, any row without the cup
## repeats instead (a second tee is allowed, a second cup is not). A hole with the cup on every row can't be stretched:
## it stays as it is and its name says so. Par stays the same.
static func stretch(hole: HoleData) -> HoleData:
	var plain := _rows_without(hole, KEEP_ROW)
	if plain.is_empty():
		plain = _rows_without(hole, "H")
	var out := HoleData.new()
	out.par = hole.par
	if plain.is_empty():
		out.hole_name = hole.hole_name + " (too short to stretch)"
		out.rows = hole.rows.duplicate()
		return out
	var extra := {}
	var wanted := ceili(hole.height() / 3.0)
	for i in wanted:
		var y: int = plain[int((i + 0.5) * plain.size() / wanted) % plain.size()]
		extra[y] = extra.get(y, 0) + 1
	var rows := PackedStringArray()
	for y in hole.height():
		for i in 1 + extra.get(y, 0):
			rows.append(hole.rows[y])
	out.hole_name = hole.hole_name + " (long)"
	out.rows = rows
	return out


## The rows of `hole` that have none of the characters in `chars`.
static func _rows_without(hole: HoleData, chars: String) -> Array[int]:
	var found: Array[int] = []
	for y in hole.height():
		var clear := true
		for c in hole.rows[y]:
			clear = clear and not c in chars
		if clear:
			found.append(y)
	return found


func is_default() -> bool:
	return cup == 0 and speed == 0 and roll == 0 and scatter == 0


## With a cup smaller than its tile, the ball keeps its exact position instead of moving to its tile's centre.
func exact() -> bool:
	return cup > 0


func cup_radius() -> float:
	return CUP_RADIUS[cup]


## Multiplier on the lie's swing speed (Clubs.swing_speed) for `club`.
func swing_speed(club: Clubs.Id) -> float:
	return CLUB_SPEED[speed][club]


## The options that are on, in a few words.
func summary() -> String:
	var parts: PackedStringArray = []
	if cup > 0:
		parts.append("cup " + CUP_NAMES[cup])
	if speed > 0:
		parts.append("clubs " + ["", "a bit faster", "much faster"][speed])
	if roll > 0:
		parts.append("roll " + ROLL_NAMES[roll])
	if scatter > 0:
		parts.append("scatter " + SCATTER_NAMES[scatter])
	return "none" if parts.is_empty() else ", ".join(parts)


## Where a ball on `cell` sits: `at` while the ball keeps its exact position, otherwise the tile's centre.
func ball_point(cell: Vector2i, at: Vector2) -> Vector2:
	return at if exact() and at.is_finite() else ShotRules.cell_center(cell)


## The lie of a ball on `cell`. A ball that stopped next to a small cup lies on the cup's tile, which plays as green.
## (At the defaults a ball never stops on the cup tile: it is holed.)
func lie(hole: HoleData, cell: Vector2i) -> TileKind.Type:
	var type := hole.get_tile(cell)
	return TileKind.Type.GREEN if type == TileKind.Type.HOLE else type


## Distance from the ball at `at` to the centre of `cell`, in tiles.
func distance(at: Vector2, cell: Vector2i) -> float:
	return at.distance_to(ShotRules.cell_center(cell))


## Like ShotRules.check_target, for a ball at `at` on `ball_cell`. Next to a small cup, the cup's own tile can be aimed at.
func check_target(hole: HoleData, ball_cell: Vector2i, at: Vector2, cell: Vector2i, reach: float) -> ShotRules.Target:
	if not exact():
		return ShotRules.check_target(hole, ball_cell, cell, reach)
	if cell == ball_cell and hole.get_tile(cell) != TileKind.Type.HOLE:
		return ShotRules.Target.BALL_TILE
	if hole.get_tile(cell) == TileKind.Type.TREES:
		return ShotRules.Target.TREES
	if distance(at, cell) > reach + ShotRules.REACH_TOLERANCE:
		return ShotRules.Target.OUT_OF_RANGE
	return ShotRules.Target.OK


## Plays a shot with `club` from the ball at `at`, in direction `angle` (radians) for `power` tiles.
## Without a smaller cup or roll this is ShotRules.resolve, after any scatter.
func resolve(hole: HoleData, at: Vector2, angle: float, power: float, club: Clubs.Id) -> Shot:
	if scatter > 0:
		angle += rng.randfn(0.0, SCATTER[scatter])
		power = maxf(0.0, power * (1.0 + rng.randfn(0.0, SCATTER[scatter])))
	var ball_cell := Vector2i(at.floor())
	var shot := Shot.new()
	if cup == 0 and roll == 0:
		_copy(ShotRules.resolve(hole, ball_cell, angle, power), shot)
		shot.rest = ShotRules.cell_center(shot.landing) if hole.is_inside(shot.landing) else shot.end
		shot.carry_end = shot.rest
		return shot

	var dir := Vector2.from_angle(angle)
	shot.end = at + dir * power
	shot.landing = ball_cell
	shot.rest = at
	_travel(hole, shot, ball_cell, at, shot.end, false)
	shot.carry_end = shot.rest
	# With the whole-tile cup, coming down on the cup's tile holes the ball, as in the rules, before any roll.
	var holed_on_landing := not exact() and hole.get_tile(shot.landing) == TileKind.Type.HOLE
	if not shot.hit_trees and not holed_on_landing:
		var run: float = power * ROLL[roll][club] * ROLL_SURFACE.get(hole.get_tile(shot.landing), 0.0)
		if run > 0.0:
			shot.end += dir * run
			_travel(hole, shot, ball_cell, shot.rest, shot.end, true)
	if not exact() and hole.is_inside(shot.landing):
		shot.rest = ShotRules.cell_center(shot.landing)

	shot.next_cell = shot.landing
	match hole.get_tile(shot.landing):
		TileKind.Type.HOLE:
			if shot.rest.distance_to(ShotRules.cell_center(shot.landing)) <= cup_radius() or not exact():
				shot.outcome = ShotRules.Outcome.HOLED
		TileKind.Type.WATER:
			shot.outcome = ShotRules.Outcome.WATER
			shot.penalty = 1
			shot.next_cell = ShotRules.water_drop_cell(hole, ball_cell, shot.path, shot.landing)
		TileKind.Type.OUT_OF_BOUNDS:
			shot.outcome = ShotRules.Outcome.OUT_OF_BOUNDS
			shot.penalty = 1
			shot.next_cell = ball_cell
	return shot


## Moves the ball along the line from `from` to `to` until it gets there or reaches trees.
## A rolling ball also stops on the first water, bunker or out-of-bounds tile.
func _travel(hole: HoleData, shot: Shot, ball_cell: Vector2i, from: Vector2, to: Vector2, rolling: bool) -> void:
	var steps := maxi(1, ceili(from.distance_to(to) / ShotRules.PATH_STEP))
	for i in range(1, steps + 1):
		var point := from.lerp(to, float(i) / steps)
		var cell := Vector2i(point.floor())
		var type := hole.get_tile(cell)
		# Like ShotRules' path, it lists the trees tile that stops the ball.
		if cell != ball_cell and (shot.path.is_empty() or shot.path.back() != cell):
			shot.path.append(cell)
		if type == TileKind.Type.TREES:
			shot.hit_trees = true
			return
		shot.landing = cell
		shot.rest = point
		if rolling and type in ROLL_STOPS:
			return


static func _copy(from: ShotRules.Result, to: Shot) -> void:
	to.end = from.end
	to.path = from.path
	to.landing = from.landing
	to.hit_trees = from.hit_trees
	to.outcome = from.outcome
	to.penalty = from.penalty
	to.next_cell = from.next_cell
