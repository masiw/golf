extends "res://tests/gd_test.gd"
## Validates the shipped content: every course in res://courses/ and its holes.
## Run this after adding or editing a hole.

const COURSE_DIR := "res://courses/"
## A minimal hole that meets every rule in openspec/specs/hole-format.
const VALID_ROWS: Array[String] = ["XXXXX", "XGHGX", "XFFFX", "XEFFX", "XXXXX"]


func _courses() -> Array[CourseData]:
	var out: Array[CourseData] = []
	for file in DirAccess.get_files_at(COURSE_DIR):
		if file.ends_with(".tres"):
			out.append(load(COURSE_DIR + file))
	return out


func test_courses_exist() -> void:
	assert_false(_courses().is_empty(), "no courses in " + COURSE_DIR)


func test_holes_are_well_formed() -> void:
	for course in _courses():
		assert_false(course.holes.is_empty(), "%s has no holes" % course.resource_path)
		for i in course.holes.size():
			var hole := course.holes[i]
			var where := "%s hole %d" % [course.resource_path.get_file(), i + 1]
			if hole == null:
				fail(where + " is null")
				continue
			where += " (%s)" % hole.resource_path.get_file()
			for problem in _problems(hole):
				fail("%s: %s" % [where, problem])


func test_valid_hole_has_no_problems() -> void:
	var problems := _problems(_hole(VALID_ROWS))
	assert_true(problems.is_empty(), ", ".join(problems))


func test_broken_holes_are_reported() -> void:
	# [rows, par, text the reported problem must contain]
	var cases := [
		[["XXXXX", "XGHGX", "XFFX", "XEFFX", "XXXXX"], 4, "wide, expected"],
		# A short row above the cup must not make the cup lookup read past the row.
		[["XXXXX", "XFFX", "XGHGX", "XEFFX", "XXXXX"], 4, "wide, expected"],
		[["XXXXX", "XGHGX", "XFQFX", "XEFFX", "XXXXX"], 4, "unknown character 'Q'"],
		[["XXXXX", "XGHGX", "FFFFX", "XEFFX", "XXXXX"], 4, "border tile at (0, 2)"],
		[["XXXXX", "XGHGX", "XFFFX", "XFFFX", "XXXXX"], 4, "no tee"],
		[["XXXXX", "XGGGX", "XFFFX", "XEFFX", "XXXXX"], 4, "0 cups"],
		[["XXXXX", "XHGHX", "XFFFX", "XEFFX", "XXXXX"], 4, "2 cups"],
		[["XXXXX", "XGFFX", "XFHFX", "XEFFX", "XXXXX"], 4, "no green next to the cup"],
		[VALID_ROWS, 2, "par 2"],
		[VALID_ROWS, 6, "par 6"],
	]
	for c: Array in cases:
		var rows: Array[String] = []
		rows.assign(c[0])
		var problems := _problems(_hole(rows, c[1]))
		var expected: String = c[2]
		var found := false
		for problem in problems:
			found = found or problem.contains(expected)
		assert_true(found, "expected a problem containing \"%s\", got %s" % [expected, problems])


func _hole(rows: Array[String], par := 4) -> HoleData:
	var hole := HoleData.new()
	hole.rows = PackedStringArray(rows)
	hole.par = par
	return hole


## Everything wrong with a hole, per openspec/specs/hole-format. Empty when the hole is valid.
func _problems(hole: HoleData) -> Array[String]:
	var problems: Array[String] = []
	if hole.par < 3 or hole.par > 5:
		problems.append("par %d is outside 3-5" % hole.par)
	if hole.height() == 0:
		problems.append("has no rows")
		return problems
	var counts := {}
	var ragged := false
	for y in hole.height():
		var row := hole.rows[y]
		if row.length() != hole.width():
			ragged = true
			problems.append("row %d is %d wide, expected %d" % [y, row.length(), hole.width()])
		for x in row.length():
			var c := row[x]
			if not TileKind.CHAR_TO_TYPE.has(c):
				problems.append("unknown character '%s' at (%d, %d)" % [c, x, y])
			counts[c] = counts.get(c, 0) + 1
			var on_edge := x == 0 or y == 0 or x == row.length() - 1 or y == hole.height() - 1
			if on_edge and c != "X":
				problems.append("border tile at (%d, %d) is '%s', expected 'X'" % [x, y, c])
	if counts.get("E", 0) == 0:
		problems.append("no tee (E)")
	var cups: int = counts.get("H", 0)
	if cups != 1:
		problems.append("%d cups (H), expected 1" % cups)
	elif not ragged:
		# Tile lookups assume equal row widths, so this check waits until the widths are fixed.
		var cup := hole.find_tile(TileKind.Type.HOLE)
		var green_next_to_cup := false
		for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			green_next_to_cup = green_next_to_cup or hole.get_tile(cup + offset) == TileKind.Type.GREEN
		if not green_next_to_cup:
			problems.append("no green next to the cup")
	return problems
