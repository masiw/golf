extends "res://tests/gd_test.gd"
## Validates the shipped content: every course in res://courses/ and its holes.
## Run this after adding or editing a hole.

const COURSE_DIR := "res://courses/"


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
			_check_hole(hole, where)


func _check_hole(hole: HoleData, where: String) -> void:
	assert_true(hole.par >= 3 and hole.par <= 5, where + " par %d outside 3-5" % hole.par)
	assert_true(hole.height() > 0, where + " has no rows")
	var counts := {}
	for y in hole.height():
		var row := hole.rows[y]
		assert_eq(row.length(), hole.width(), where + " row %d width" % y)
		for x in row.length():
			var c := row[x]
			assert_true(TileKind.CHAR_TO_TYPE.has(c), where + " unknown char '%s' at (%d, %d)" % [c, x, y])
			counts[c] = counts.get(c, 0) + 1
			var on_edge := x == 0 or y == 0 or x == row.length() - 1 or y == hole.height() - 1
			if on_edge and c != "X":
				fail(where + " border tile at (%d, %d) is '%s', expected 'X'" % [x, y, c])
	assert_true(counts.get("E", 0) >= 1, where + " has no tee (E)")
	assert_eq(counts.get("H", 0), 1, where + " hole (H) count")
	var hole_cell := hole.find_tile(TileKind.Type.HOLE)
	var green_next_to_hole := false
	for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if hole.get_tile(hole_cell + offset) == TileKind.Type.GREEN:
			green_next_to_hole = true
	assert_true(green_next_to_hole, where + " hole is not on a green")
