extends "res://tests/gd_test.gd"
## The hole checks in HoleCheck, on small made-up holes. tests/test_courses.gd runs them on the shipped holes.

## A small hole that meets every rule in openspec/specs/hole-format. Its X frame is optional.
const VALID_ROWS: Array[String] = ["XXXXX", "XGHGX", "XFFFX", "XEFFX", "XXXXX"]


func test_valid_hole_has_no_problems() -> void:
	var problems := HoleCheck.problems(_hole(VALID_ROWS))
	assert_true(problems.is_empty(), ", ".join(problems))


func test_playable_tiles_on_the_edge_are_valid() -> void:
	# The grid edge is the course boundary: tee, fairway, green and cup may sit on it, with no X anywhere.
	# The cup in the corner also makes the green check read cells outside the grid.
	var problems := HoleCheck.problems(_hole(["HGF", "GFF", "FFE"]))
	assert_true(problems.is_empty(), ", ".join(problems))


func test_broken_holes_are_reported() -> void:
	# [rows, par, text the reported problem must contain]
	var cases := [
		[["XXXXX", "XGHGX", "XFFX", "XEFFX", "XXXXX"], 4, "wide, expected"],
		# A short row above the cup must not make the cup lookup read past the row.
		[["XXXXX", "XFFX", "XGHGX", "XEFFX", "XXXXX"], 4, "wide, expected"],
		[["XXXXX", "XGHGX", "XFQFX", "XEFFX", "XXXXX"], 4, "unknown character 'Q'"],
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
		var problems := HoleCheck.problems(_hole(rows, c[1]))
		var expected: String = c[2]
		var found := false
		for problem in problems:
			found = found or problem.contains(expected)
		assert_true(found, "expected a problem containing \"%s\", got %s" % [expected, problems])


func test_hole_without_par_is_reported() -> void:
	var hole := HoleData.new()
	hole.rows = PackedStringArray(VALID_ROWS)
	var problems := HoleCheck.problems(hole)
	assert_eq(problems.size(), 1, ", ".join(problems))
	assert_true(", ".join(problems).contains("par 0"), ", ".join(problems))


func _hole(rows: Array[String], par := 4) -> HoleData:
	var hole := HoleData.new()
	hole.rows = PackedStringArray(rows)
	hole.par = par
	return hole
