extends "res://tests/gd_test.gd"
## Base of the suites that edit courses in the course tool: a small project of its own under user://, removed after
## each test, and a panel that works on it. Not a suite itself (its name does not start with test_).

const HolePanel := preload("res://addons/course_tool/hole_panel.gd")
const DIR := "user://test_course_tool_project"
const HOLES := DIR + "/holes"
const COURSES := DIR + "/courses"
const LIST := COURSES + "/course_list.tres"


func _cleanup() -> void:
	super._cleanup()
	_remove_files()


func _remove_files() -> void:
	for dir: String in [HOLES, COURSES, DIR]:
		if DirAccess.dir_exists_absolute(dir):
			for file in DirAccess.get_files_at(dir):
				DirAccess.remove_absolute(dir.path_join(file))
			DirAccess.remove_absolute(dir)


## A panel with two courses, all written to files: "First" with the holes A, B and C, "Second" with D.
func _project_panel() -> HolePanel:
	_remove_files()
	DirAccess.make_dir_recursive_absolute(HOLES)
	DirAccess.make_dir_recursive_absolute(COURSES)
	var list := CourseList.new()
	list.courses = [
		_course("First", "course_01.tres", [_hole("A", 1), _hole("B", 2), _hole("C", 3)]),
		_course("Second", "course_02.tres", [_hole("D", 4)]),
	]
	_write(list, LIST)
	var panel: HolePanel = add_node(HolePanel.new())
	panel.holes_dir = HOLES
	panel.courses_dir = COURSES
	panel.course_list_path = LIST
	panel.course_list = list
	return panel


## A valid hole in the file hole_NN.tres.
func _hole(hole_name: String, number: int) -> HoleData:
	var hole := HoleData.new()
	hole.hole_name = hole_name
	hole.par = 4
	hole.rows = PackedStringArray(["EF", "GH"])
	_write(hole, HOLES.path_join("hole_%02d.tres" % number))
	return hole


func _course(course_name: String, file: String, holes: Array[HoleData]) -> CourseData:
	var course := CourseData.new()
	course.course_name = course_name
	course.holes = holes
	_write(course, COURSES.path_join(file))
	return course


func _write(resource: Resource, path: String) -> void:
	resource.take_over_path(path)
	assert_eq(ResourceSaver.save(resource), OK, path)


## Reads a file again, and the files it refers to, rather than what is in memory.
func _read(path: String) -> Resource:
	return ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP)


func _hole_names(course: CourseData) -> Array[String]:
	var names: Array[String] = []
	for hole in course.holes:
		names.append(hole.hole_name)
	return names


func _course_names(list: CourseList) -> Array[String]:
	var names: Array[String] = []
	for course in list.courses:
		names.append(course.course_name)
	return names


## Every file's content by its name.
func _contents() -> Dictionary[String, String]:
	var contents: Dictionary[String, String] = {}
	for dir: String in [HOLES, COURSES]:
		for file in DirAccess.get_files_at(dir):
			contents[file] = FileAccess.get_file_as_string(dir.path_join(file))
	return contents


## The panel's own undo history, which the tests undo and redo through.
func _history(panel: HolePanel) -> UndoRedo:
	return panel.undo_redo as UndoRedo


## Paints the top-left cell of the shown hole, as one stroke.
func _paint_corner(panel: HolePanel, type: TileKind.Type) -> void:
	panel.palette_buttons[type].pressed.emit()
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = panel.view.cell_center(Vector2i.ZERO)
	panel.view._gui_input(event)
	event.pressed = false
	panel.view._gui_input(event)
