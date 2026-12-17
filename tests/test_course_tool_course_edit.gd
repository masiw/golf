extends "res://tests/gd_test.gd"
## The course tool's rules for courses: new file names, the new blank hole, order and drafts
## (openspec/specs/course-tool).

const CourseEdit := preload("res://addons/course_tool/course_edit.gd")
const DIR := "user://test_course_edit"


func _cleanup() -> void:
	super._cleanup()
	if DirAccess.dir_exists_absolute(DIR):
		for file in DirAccess.get_files_at(DIR):
			DirAccess.remove_absolute(DIR.path_join(file))
		DirAccess.remove_absolute(DIR)


func _make_files(files: Array[String]) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	for file in files:
		FileAccess.open(DIR.path_join(file), FileAccess.WRITE).close()


func _named(hole_name: String) -> HoleData:
	var hole := HoleData.new()
	hole.hole_name = hole_name
	return hole


func _names(holes: Array) -> Array[String]:
	var names: Array[String] = []
	for hole: HoleData in holes:
		names.append(hole.hole_name)
	return names


func test_next_file_in_an_empty_folder() -> void:
	_make_files([])
	assert_eq(CourseEdit.next_file(DIR, "hole_"), DIR + "/hole_01.tres")


func test_next_file_does_not_fill_gaps() -> void:
	_make_files(["hole_01.tres", "hole_04.tres", "hole_02.tres"])
	assert_eq(CourseEdit.next_file(DIR, "hole_"), DIR + "/hole_05.tres")


func test_next_file_past_99() -> void:
	_make_files(["hole_99.tres"])
	assert_eq(CourseEdit.next_file(DIR, "hole_"), DIR + "/hole_100.tres")
	_make_files(["hole_100.tres"])
	assert_eq(CourseEdit.next_file(DIR, "hole_"), DIR + "/hole_101.tres", "by number, not by name")


func test_next_file_ignores_other_files() -> void:
	_make_files(["course_list.tres", "course_02.tres", "course_07.txt", "hole_09.tres"])
	assert_eq(CourseEdit.next_file(DIR, "course_"), DIR + "/course_03.tres")


func test_next_file_skips_a_path_still_in_use() -> void:
	_make_files(["hole_01.tres"])
	var deleted := HoleData.new()
	deleted.take_over_path(DIR + "/hole_02.tres")
	assert_eq(CourseEdit.next_file(DIR, "hole_"), DIR + "/hole_03.tres")


func test_blank_hole() -> void:
	var hole := CourseEdit.blank_hole()
	assert_eq(hole.hole_name, "New hole")
	assert_eq(hole.par, 0)
	assert_eq(hole.rows.size(), CourseEdit.NEW_HOLE_SIZE.y)
	for row in hole.rows:
		assert_eq(row, "R".repeat(CourseEdit.NEW_HOLE_SIZE.x))


func test_own_file() -> void:
	var hole := HoleData.new()
	assert_false(CourseEdit.has_own_file(null), "nothing")
	assert_false(CourseEdit.has_own_file(hole), "no path")
	hole.resource_path = "user://course.tres::HoleData_1"
	assert_false(CourseEdit.has_own_file(hole), "inside another file")
	hole.resource_path = "user://test_course_edit_hole.tres"
	assert_true(CourseEdit.has_own_file(hole), "a file")


func test_moves_at_both_ends() -> void:
	var holes: Array[HoleData] = [_named("A"), _named("B"), _named("C")]
	assert_false(CourseEdit.can_move(holes, holes[0], -1), "first one up")
	assert_true(CourseEdit.can_move(holes, holes[0], 1), "first one down")
	assert_true(CourseEdit.can_move(holes, holes[2], -1), "last one up")
	assert_false(CourseEdit.can_move(holes, holes[2], 1), "last one down")
	assert_false(CourseEdit.can_move(holes, _named("D"), 1), "not in the list")


func test_moving() -> void:
	var holes: Array[HoleData] = [_named("A"), _named("B"), _named("C")]
	assert_eq(_names(CourseEdit.moved(holes, holes[2], 1)), ["A", "C", "B"] as Array[String], "up")
	assert_eq(_names(CourseEdit.moved(holes, holes[0], 1)), ["B", "A", "C"] as Array[String], "down")
	assert_eq(_names(CourseEdit.moved(holes, _named("D"), 1)), ["A", "B", "C"] as Array[String], "not in the list")
	assert_eq(_names(holes), ["A", "B", "C"] as Array[String], "the array given is unchanged")


func test_removing_and_inserting() -> void:
	var holes: Array[HoleData] = [_named("A"), _named("B"), _named("C")]
	var less := CourseEdit.without(holes, holes[1])
	assert_eq(_names(less), ["A", "C"] as Array[String])
	assert_eq(_names(CourseEdit.inserted(less, holes[1], 1)), ["A", "B", "C"] as Array[String], "back in its place")
	assert_eq(_names(CourseEdit.inserted(less, holes[1], 9)), ["A", "C", "B"] as Array[String], "past the end")
	assert_eq(holes.size(), 3, "the array given is unchanged")


func test_which_holes_can_be_removed() -> void:
	var on_file := _named("On file")
	on_file.resource_path = "user://test_course_edit_hole.tres"
	var embedded := _named("Embedded")
	embedded.resource_path = "user://course.tres::HoleData_1"
	var course := CourseData.new()
	course.holes = [on_file, embedded]
	assert_true(CourseEdit.can_remove(course, on_file))
	assert_false(CourseEdit.can_remove(course, embedded), "no file to keep")
	assert_false(CourseEdit.can_remove(course, null), "no hole")
	assert_false(CourseEdit.can_remove(null, on_file), "no course")
	course.holes = [embedded]
	assert_false(CourseEdit.can_remove(course, on_file), "not on the course")
	course.holes = [on_file]
	assert_false(CourseEdit.can_remove(course, on_file), "the last hole")


func test_drafts_are_on_no_course() -> void:
	var holes: Array[HoleData] = [_named("On first"), _named("Draft"), _named("On second"), _named("Other draft")]
	var first := CourseData.new()
	first.holes = [holes[0]]
	var second := CourseData.new()
	second.holes = [holes[2]]
	var list := CourseList.new()
	list.courses = [first, second]
	assert_eq(_names(CourseEdit.drafts(list, holes)), ["Draft", "Other draft"] as Array[String])
