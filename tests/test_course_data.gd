extends "res://tests/gd_test.gd"
## Courses and the course list say when they change, so the course tool's list can follow them.

var _emitted := 0


func test_setting_a_course_property_emits_changed() -> void:
	var course := CourseData.new()
	course.changed.connect(_on_changed)
	course.course_name = "Hills"
	assert_eq(_emitted, 1, "after the name is set")
	assert_eq(course.course_name, "Hills")
	course.holes = [HoleData.new()]
	assert_eq(_emitted, 2, "after the holes are set")
	assert_eq(course.holes.size(), 1)


func test_setting_the_courses_emits_changed() -> void:
	var list := CourseList.new()
	list.changed.connect(_on_changed)
	list.courses = [CourseData.new()]
	assert_eq(_emitted, 1)
	assert_eq(list.courses.size(), 1)


func _on_changed() -> void:
	_emitted += 1
