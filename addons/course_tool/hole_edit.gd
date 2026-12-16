@tool
extends RefCounted
## The course tool's editing rules on a hole's rows: painting, stroke lines and resizing.
##
## Static functions only. Each returns new rows and never changes the rows it is given; an edit that
## cannot be made (a size limit, a cell without a tile) returns the rows unchanged, so callers compare
## to see whether anything changed. Rows of different widths and unknown characters are handled, so a
## broken hole can be repaired. Preloaded rather than a class_name, so the addon adds nothing to the
## game's global classes.

## The character of every new tile (rough).
const FILL := "R"
## The largest hole the tool makes, in tiles: larger than the tallest existing hole (10 × 22).
const MAX_SIZE := Vector2i(20, 40)


## `rows` with the tile at `cell` set to `c`. Unchanged for a cell without a tile: outside the grid
## or past the end of a short row.
static func paint(rows: PackedStringArray, cell: Vector2i, c: String) -> PackedStringArray:
	if cell.y < 0 or cell.y >= rows.size() or cell.x < 0 or cell.x >= rows[cell.y].length():
		return rows
	var row := rows[cell.y]
	if row[cell.x] == c:
		return rows
	var out := rows.duplicate()
	out[cell.y] = row.substr(0, cell.x) + c + row.substr(cell.x + 1)
	return out


## The cells on the straight line from `from` to `to`, both included, in order (Bresenham), so a
## stroke painted between two pointer positions leaves no gaps.
static func line(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var d := (to - from).abs()
	var step := Vector2i(signi(to.x - from.x), signi(to.y - from.y))
	var error := d.x - d.y
	var cell := from
	while true:
		cells.append(cell)
		if cell == to:
			break
		var twice := error * 2
		if twice > -d.y:
			error -= d.y
			cell.x += step.x
		if twice < d.x:
			error += d.x
			cell.y += step.y
	return cells


## `rows` with a row of FILL, as wide as the widest row but at least one tile, added at the top or bottom,
## so a hole whose rows are all empty gets a tile. A hole with no rows becomes one FILL tile.
## Unchanged at MAX_SIZE.y rows.
static func add_row(rows: PackedStringArray, at_top: bool) -> PackedStringArray:
	if rows.is_empty():
		return PackedStringArray([FILL])
	if rows.size() >= MAX_SIZE.y:
		return rows
	var out := rows.duplicate()
	var new_row := FILL.repeat(maxi(_width(rows), 1))
	if at_top:
		out.insert(0, new_row)
	else:
		out.append(new_row)
	return out


## `rows` without its top or bottom row. Unchanged with one row or none, and when every row left would be
## empty, so a hole that has a tile keeps one.
static func remove_row(rows: PackedStringArray, at_top: bool) -> PackedStringArray:
	if rows.size() <= 1:
		return rows
	var out := rows.duplicate()
	out.remove_at(0 if at_top else out.size() - 1)
	if _width(out) == 0 and _width(rows) > 0:
		return rows
	return out


## `rows` with every row padded with FILL to the widest width, then one FILL more at the left or right.
## A hole with no rows becomes one FILL tile. Unchanged when the widest row is MAX_SIZE.x long.
static func add_column(rows: PackedStringArray, at_left: bool) -> PackedStringArray:
	if rows.is_empty():
		return PackedStringArray([FILL])
	if _width(rows) >= MAX_SIZE.x:
		return rows
	var out := _padded(rows)
	for y in out.size():
		out[y] = FILL + out[y] if at_left else out[y] + FILL
	return out


## `rows` with every row padded with FILL to the widest width, then one tile shorter at the left or right.
## Unchanged when the widest row is one tile long or shorter.
static func remove_column(rows: PackedStringArray, at_left: bool) -> PackedStringArray:
	if _width(rows) <= 1:
		return rows
	var out := _padded(rows)
	for y in out.size():
		out[y] = out[y].substr(1) if at_left else out[y].left(-1)
	return out


## The length of the widest row.
static func _width(rows: PackedStringArray) -> int:
	var width := 0
	for row in rows:
		width = maxi(width, row.length())
	return width


## A copy of `rows` with short rows filled with FILL at their end.
static func _padded(rows: PackedStringArray) -> PackedStringArray:
	var width := _width(rows)
	var out := rows.duplicate()
	for y in out.size():
		out[y] += FILL.repeat(width - out[y].length())
	return out
