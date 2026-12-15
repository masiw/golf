extends "res://tests/gd_test.gd"
## Validates the shipped content: the course list, every course in it and its holes,
## and that no course file in res://courses/ is left out of the list. tests/test_hole_check.gd tests the hole checks.
## Run this after adding or editing a hole or a course.

const COURSE_DIR := "res://courses/"
const COURSE_LIST := "res://courses/course_list.tres"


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
			for problem in HoleCheck.problems(hole):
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
