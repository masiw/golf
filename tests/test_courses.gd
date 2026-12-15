extends "res://tests/gd_test.gd"
## Validates the shipped content: the course list, every course in it and its holes,
## and that no course file in res://courses/ is left out of the list.
## Run this after adding or editing a hole or a course.

const COURSE_DIR := "res://courses/"
const COURSE_LIST := "res://courses/course_list.tres"
## A small hole that meets every rule in openspec/specs/hole-format. Its X frame is optional.
const VALID_ROWS: Array[String] = ["XXXXX", "XGHGX", "XFFFX", "XEFFX", "XXXXX"]


func _list() -> CourseList:
	return load(COURSE_LIST)


func test_course_list_has_named_courses() -> void:
	var list := _list()
	assert_false(list.courses.is_empty(), "no courses in " + COURSE_LIST)
	for i in list.courses.size():
		var course := list.courses[i]
		if course == null:
			fail("course %d in the list is null" % (i + 1))
			continue
		assert_false(course.course_name.strip_edges().is_empty(), "%s has no name" % course.resource_path.get_file())


func test_holes_are_well_formed() -> void:
	for course in _list().courses:
		if course == null:
			continue  # reported by test_course_list_has_named_courses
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


func test_no_course_is_left_out_of_the_list() -> void:
	var missing := _left_out(_list())
	assert_true(missing.is_empty(), "not in %s: %s" % [COURSE_LIST.get_file(), ", ".join(missing)])


func test_course_left_out_of_the_list_is_named() -> void:
	var shipped := _list()
	if shipped.courses.is_empty() or shipped.courses[0] == null:
		fail("needs a first course in " + COURSE_LIST)
		return
	var first := shipped.courses[0]
	var file := first.resource_path.get_file()
	var partial := CourseList.new()
	assert_true(_left_out(partial).has(file), "%s not reported when left out" % file)
	partial.courses.append(first)
	assert_false(_left_out(partial).has(file), "%s reported although listed" % file)


## File names of the courses in res://courses/ that `list` does not contain.
func _left_out(list: CourseList) -> Array[String]:
	var listed := {}
	for course in list.courses:
		if course != null:
			listed[course.resource_path] = true
	var missing: Array[String] = []
	for file in DirAccess.get_files_at(COURSE_DIR):
		var path := COURSE_DIR + file
		if not file.ends_with(".tres") or path == COURSE_LIST:
			continue
		if load(path) is CourseData and not listed.has(path):
			missing.append(file)
	return missing


func test_valid_hole_has_no_problems() -> void:
	var problems := _problems(_hole(VALID_ROWS))
	assert_true(problems.is_empty(), ", ".join(problems))


func test_playable_tiles_on_the_edge_are_valid() -> void:
	# The grid edge is the course boundary: tee, fairway, green and cup may sit on it, with no X anywhere.
	# The cup in the corner also makes the green check read cells outside the grid.
	var problems := _problems(_hole(["HGF", "GFF", "FFE"]))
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
		var problems := _problems(_hole(rows, c[1]))
		var expected: String = c[2]
		var found := false
		for problem in problems:
			found = found or problem.contains(expected)
		assert_true(found, "expected a problem containing \"%s\", got %s" % [expected, problems])


func test_hole_without_par_is_reported() -> void:
	var hole := HoleData.new()
	hole.rows = PackedStringArray(VALID_ROWS)
	var problems := _problems(hole)
	assert_eq(problems.size(), 1, ", ".join(problems))
	assert_true(", ".join(problems).contains("par 0"), ", ".join(problems))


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
