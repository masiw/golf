class_name HoleCheck
extends RefCounted
## The checks every hole on a course must pass, shared by the course tests and the course tool.
## Behaviour is specified in openspec/specs/hole-format.


## Everything wrong with a hole. Empty when the hole is valid.
static func problems(hole: HoleData) -> Array[String]:
	var found: Array[String] = []
	if hole.par < 3 or hole.par > 5:
		found.append("par %d is outside 3-5" % hole.par)
	if hole.height() == 0:
		found.append("has no rows")
		return found
	var counts := {}
	var ragged := false
	for y in hole.height():
		var row := hole.rows[y]
		if row.length() != hole.width():
			ragged = true
			found.append("row %d is %d wide, expected %d" % [y, row.length(), hole.width()])
		for x in row.length():
			var c := row[x]
			if not TileKind.CHAR_TO_TYPE.has(c):
				found.append("unknown character '%s' at (%d, %d)" % [c, x, y])
			counts[c] = counts.get(c, 0) + 1
	if counts.get("E", 0) == 0:
		found.append("no tee (E)")
	var cups: int = counts.get("H", 0)
	if cups != 1:
		found.append("%d cups (H), expected 1" % cups)
	elif not ragged:
		# Tile lookups assume equal row widths, so this check waits until the widths are fixed.
		var cup := hole.find_tile(TileKind.Type.HOLE)
		var green_next_to_cup := false
		for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			green_next_to_cup = green_next_to_cup or hole.get_tile(cup + offset) == TileKind.Type.GREEN
		if not green_next_to_cup:
			found.append("no green next to the cup")
	return found
