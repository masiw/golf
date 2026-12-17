extends "res://tests/gd_test.gd"
## Validates the shipped content: the course list, every course in it and its holes,
## that no course file in res://courses/ is left out of the list, and that no hole is on two courses or twice on one.
## tests/test_hole_check.gd tests the hole checks.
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


func test_every_hole_is_on_one_course() -> void:
	for problem in _shared_holes(_list()):
		fail(problem)


func test_hole_on_two_courses_is_named() -> void:
	var shared := _made_up_hole("hole_a.tres")
	var list := CourseList.new()
	list.courses = [
		_made_up_course("course_a.tres", [shared, _made_up_hole("hole_b.tres")]),
		_made_up_course("course_b.tres", [_made_up_hole("hole_c.tres"), shared]),
	]
	assert_eq(_shared_holes(list), ["hole_a.tres is on course_a.tres and on course_b.tres"] as Array[String])


func test_hole_twice_on_a_course_is_named() -> void:
	var twice := _made_up_hole("hole_a.tres")
	var list := CourseList.new()
	list.courses = [_made_up_course("course_a.tres", [twice, _made_up_hole("hole_b.tres"), twice])]
	assert_eq(_shared_holes(list), ["hole_a.tres is 2 times on course_a.tres"] as Array[String])


func test_draft_hole_is_allowed() -> void:
	# A draft is on no course, so nothing the checks read leads to it: neither the shared holes check
	# nor the hole checks, which go through the list.
	var draft := _made_up_hole("hole_draft.tres")
	var list := CourseList.new()
	list.courses = [_made_up_course("course_a.tres", [_made_up_hole("hole_a.tres")])]
	assert_false(list.courses[0].holes.has(draft), "on no course")
	assert_eq(_shared_holes(list), [] as Array[String])


## One message per hole that is on more than one course of `list`, or more than once on a course,
## naming the hole's and the courses' files.
func _shared_holes(list: CourseList) -> Array[String]:
	# Hole -> course -> how often the hole is on that course.
	var places: Dictionary[HoleData, Dictionary] = {}
	for course in list.courses:
		if course == null:
			continue  # reported by test_course_list_has_named_courses
		for hole in course.holes:
			if hole == null:
				continue  # reported by test_holes_are_well_formed
			var on: Dictionary = places.get_or_add(hole, {})
			on[course] = on.get(course, 0) + 1
	var found: Array[String] = []
	for hole in places:
		var on: Dictionary = places[hole]
		var where := PackedStringArray()
		var shared := on.size() > 1
		for course: CourseData in on:
			var times: int = on[course]
			shared = shared or times > 1
			var file := course.resource_path.get_file()
			where.append("on %s" % file if times == 1 else "%d times on %s" % [times, file])
		if shared:
			found.append("%s is %s" % [hole.resource_path.get_file(), " and ".join(where)])
	return found


func _made_up_hole(file: String) -> HoleData:
	var hole := HoleData.new()
	hole.take_over_path("user://" + file)
	return hole


func _made_up_course(file: String, holes: Array[HoleData]) -> CourseData:
	var course := CourseData.new()
	course.holes = holes
	course.take_over_path("user://" + file)
	return course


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
