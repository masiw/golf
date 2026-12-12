class_name Clubs
extends RefCounted
## Club data: base range, and how the lie (tile the ball sits on) affects each club.

enum Id { DRIVER, WOOD, IRON, WEDGE, PUTTER }

const NAMES: Array[String] = ["Driver", "Wood", "Iron", "Wedge", "Putter"]

## Maximum carry in tiles from a perfect lie.
const RANGE: Array[float] = [9.0, 7.5, 6.0, 3.5, 3.0]

## Distance multiplier per lie, one column per club (Driver, Wood, Iron, Wedge, Putter).
## 0 means the club can't be used from that lie.
const LIE_DISTANCE := {
	TileKind.Type.TEE: [1.0, 1.0, 1.0, 1.0, 0.0],
	TileKind.Type.FAIRWAY: [0.9, 1.0, 1.0, 1.0, 0.0],
	TileKind.Type.FRINGE: [0.8, 0.9, 1.0, 1.0, 1.0],
	TileKind.Type.ROUGH: [0.6, 0.75, 0.85, 0.9, 0.0],
	TileKind.Type.DEEP_ROUGH: [0.4, 0.5, 0.65, 0.8, 0.0],
	TileKind.Type.BUNKER: [0.25, 0.35, 0.6, 0.9, 0.0],
	TileKind.Type.GREEN: [0.0, 0.0, 0.0, 0.0, 1.0],
}

## How fast the aiming beam and power bar move from each lie. Higher is harder.
const LIE_SWING_SPEED := {
	TileKind.Type.ROUGH: 1.3,
	TileKind.Type.DEEP_ROUGH: 1.6,
	TileKind.Type.BUNKER: 1.5,
}


static func max_range(club: Id, lie: TileKind.Type) -> float:
	var row: Array = LIE_DISTANCE.get(lie, [0.0, 0.0, 0.0, 0.0, 0.0])
	return RANGE[club] * row[club]


static func is_allowed(club: Id, lie: TileKind.Type) -> bool:
	return max_range(club, lie) > 0.0


static func swing_speed(lie: TileKind.Type) -> float:
	return LIE_SWING_SPEED.get(lie, 1.0)


## Shortest club that reaches `distance`, or the longest-reaching club if none does.
static func suggest(lie: TileKind.Type, distance: float) -> Id:
	var best := Id.DRIVER
	var best_range := -1.0
	var reaching := -1
	var reaching_range := INF
	for club: Id in Id.values():
		var r := max_range(club, lie)
		if r <= 0.0:
			continue
		if r > best_range:
			best_range = r
			best = club
		if r >= distance and r < reaching_range:
			reaching_range = r
			reaching = club
	return reaching if reaching >= 0 else best
