extends "res://tests/course_tool_project.gd"
## The course tool's panel: editing, creating and saving courses (openspec/specs/course-tool), on files under user://.
## tests/test_course_tool_tree.gd tests the list of courses. The editor's own save and quit are checked by hand.

const CourseEdit := preload("res://addons/course_tool/course_edit.gd")


# Editing courses.

func test_moving_a_hole() -> void:
	var panel := _project_panel()
	var course := panel.course_list.courses[0]
	panel.move_hole(course, course.holes[2], -1)
	assert_eq(_hole_names(course), ["A", "C", "B"] as Array[String])
	assert_true(panel.is_unsaved(course), "the course is unsaved")
	assert_false(panel.is_unsaved(panel.course_list), "the list is not")
	assert_eq(_history(panel).get_history_count(), 1, "one step")


func test_moving_a_course() -> void:
	var panel := _project_panel()
	panel.move_course(panel.course_list.courses[1], -1)
	assert_eq(_course_names(panel.course_list), ["Second", "First"] as Array[String])
	assert_true(panel.is_unsaved(panel.course_list), "the list is unsaved")
	for course in panel.course_list.courses:
		assert_false(panel.is_unsaved(course), "%s is not" % course.course_name)
	assert_eq(_history(panel).get_history_count(), 1, "one step")


func test_ends_of_the_order() -> void:
	var panel := _project_panel()
	var list := panel.course_list
	panel.move_hole(list.courses[0], list.courses[0].holes[0], -1)
	panel.move_hole(list.courses[0], list.courses[0].holes[2], 1)
	panel.move_course(list.courses[0], -1)
	panel.move_course(list.courses[1], 1)
	assert_eq(_hole_names(list.courses[0]), ["A", "B", "C"] as Array[String])
	assert_eq(_course_names(list), ["First", "Second"] as Array[String])
	assert_eq(_history(panel).get_history_count(), 0, "no step")
	assert_eq(panel.unsaved_status(), "", "nothing unsaved")


func test_renaming_a_course() -> void:
	var panel := _project_panel()
	var course := panel.course_list.courses[0]
	for refused: String in ["", "   ", "First"]:
		panel.rename_course(course, refused)
		assert_eq(course.course_name, "First", "'%s' changes nothing" % refused)
	assert_false(panel.is_unsaved(course), "not unsaved")
	assert_eq(_history(panel).get_history_count(), 0, "no step")
	panel.rename_course(course, "Hills")
	assert_eq(course.course_name, "Hills")
	assert_true(panel.is_unsaved(course), "unsaved")


func test_removing_a_hole() -> void:
	var panel := _project_panel()
	var course := panel.course_list.courses[0]
	var removed := course.holes[1]
	var files := _contents()
	assert_eq(panel.drafts(), [] as Array[HoleData], "no drafts before")
	panel.remove_hole(course, removed)
	assert_eq(_hole_names(course), ["A", "C"] as Array[String])
	assert_true(panel.is_unsaved(course), "the course is unsaved")
	assert_eq(_contents(), files, "no file changed")
	assert_eq(panel.drafts(), [removed] as Array[HoleData], "a draft now")


func test_last_hole_of_a_course() -> void:
	var panel := _project_panel()
	var course := panel.course_list.courses[1]
	panel.remove_hole(course, course.holes[0])
	assert_eq(_hole_names(course), ["D"] as Array[String])
	assert_false(panel.is_unsaved(course))


func test_adding_a_draft() -> void:
	var panel := _project_panel()
	var draft := _hole("Draft", 5)
	var first := panel.course_list.courses[0]
	assert_eq(panel.drafts(), [draft] as Array[HoleData], "only the draft is offered")
	panel.add_draft(first, panel.course_list.courses[1].holes[0])
	assert_eq(_hole_names(first), ["A", "B", "C"] as Array[String], "a hole on a course is not added")
	panel.add_draft(first, draft)
	assert_eq(_hole_names(first), ["A", "B", "C", "Draft"] as Array[String])
	assert_true(panel.is_unsaved(first), "unsaved")
	assert_eq(panel.drafts(), [] as Array[HoleData], "no longer offered")


func test_undoing_and_redoing_course_edits() -> void:
	var panel := _project_panel()
	var list := panel.course_list
	var first := list.courses[0]
	var second := list.courses[1]
	var draft := _hole("Draft", 5)
	var edits: Array[Callable] = [
		panel.rename_course.bind(first, "Hills"),
		panel.move_hole.bind(first, first.holes[2], -1),
		panel.remove_hole.bind(first, first.holes[0]),
		panel.add_draft.bind(second, draft),
		panel.move_course.bind(second, -1),
	]
	# What each edit changes, and so marks unsaved.
	var changed: Array[Resource] = [first, first, first, second, list]
	var states: Array[String] = [_state(list)]
	for edit in edits:
		edit.call()
		states.append(_state(list))
	assert_eq(states[-1], "Second: D, Draft | Hills: C, B", "all edits made")
	for i in range(edits.size() - 1, -1, -1):
		assert_eq(panel.save_all(), PackedStringArray())
		_history(panel).undo()
		assert_eq(_state(list), states[i], "edit %d undone" % i)
		assert_eq(panel.unsaved_status().split("\n").slice(1), PackedStringArray([changed[i].resource_path]),
				"undoing edit %d marks what it changed" % i)
	assert_false(_history(panel).has_undo(), "a step per edit")
	for i in edits.size():
		assert_eq(panel.save_all(), PackedStringArray())
		_history(panel).redo()
		assert_eq(_state(list), states[i + 1], "edit %d redone" % i)
		assert_eq(panel.unsaved_status().split("\n").slice(1), PackedStringArray([changed[i].resource_path]),
				"redoing edit %d marks what it changed" % i)


func test_course_edits_in_the_same_history() -> void:
	var panel := _project_panel()
	var course := panel.course_list.courses[0]
	panel.hole = course.holes[0]
	_paint_corner(panel, TileKind.Type.WATER)
	panel.move_hole(course, course.holes[0], 1)
	assert_eq(_hole_names(course), ["B", "A", "C"] as Array[String])
	_history(panel).undo()
	assert_eq(_hole_names(course), ["A", "B", "C"] as Array[String], "the move first")
	assert_eq(panel.hole.rows[0], "WF", "still painted")
	_history(panel).undo()
	assert_eq(panel.hole.rows[0], "EF", "then the painting")


# Saving courses.

func test_saving_the_courses() -> void:
	var panel := _project_panel()
	var list := panel.course_list
	var first := list.courses[0]
	var hole := first.holes[0]
	panel.hole = hole
	_paint_corner(panel, TileKind.Type.WATER)
	panel.rename_course(first, "Hills")
	panel.move_course(first, 1)
	panel.course_tree.save_button.pressed.emit()
	var saved: CourseList = _read(LIST)
	assert_eq(_course_names(saved), ["Second", "Hills"] as Array[String], "new order and name")
	assert_false(panel.is_unsaved(first), "course saved")
	assert_false(panel.is_unsaved(list), "list saved")
	assert_true(panel.is_unsaved(hole), "holes have a Save of their own")


func test_saving_everything_saves_courses() -> void:
	# The editor's save.
	var panel := _project_panel()
	var first := panel.course_list.courses[0]
	panel.hole = first.holes[0]
	_paint_corner(panel, TileKind.Type.WATER)
	panel.move_hole(first, first.holes[0], 1)
	panel.move_course(first, 1)
	assert_eq(panel.save_all(), PackedStringArray(), "no failures")
	var saved: CourseList = _read(LIST)
	assert_eq(_state(saved), "Second: D | First: B, A, C")
	assert_eq(saved.courses[1].holes[1].rows[0], "WF", "the hole too")
	assert_eq(panel.unsaved_status(), "", "nothing unsaved")


func test_unsaved_mark_stays_with_its_course() -> void:
	var panel := _project_panel()
	var first := panel.course_list.courses[0]
	var second := panel.course_list.courses[1]
	panel.rename_course(first, "Hills")
	panel.rename_course(second, "Lakes")
	assert_true(panel.create_hole(second), "created")
	assert_true(panel.is_unsaved(first), "the first course")
	assert_false(panel.is_unsaved(second), "the second one is saved")


func test_closing_with_unsaved_courses() -> void:
	var panel := _project_panel()
	var first := panel.course_list.courses[0]
	panel.rename_course(first, "Hills")
	assert_true(panel.unsaved_status().contains(first.resource_path), panel.unsaved_status())
	assert_false(panel.unsaved_status().contains(LIST), "the list is not unsaved")
	panel.move_course(first, 1)
	assert_true(panel.unsaved_status().contains(LIST), panel.unsaved_status())


func test_course_that_cannot_be_written() -> void:
	var panel := _project_panel()
	var first := panel.course_list.courses[0]
	var reports := _fail_write(panel, 1)
	var before := _contents()
	panel.rename_course(first, "Hills")
	var failure := HolePanel.save_failure(first.resource_path, ERR_FILE_CANT_WRITE)
	assert_eq(panel.save_courses(), PackedStringArray([failure]))
	assert_eq(_contents(), before, "the file is as before, with no copy left")
	assert_true(panel.is_unsaved(first), "still unsaved")
	assert_eq(panel.course_tree.message.text, failure, "shown")
	assert_eq(reports, [failure] as Array[String], "reported")
	assert_eq(panel.save_courses(), PackedStringArray(), "the next save works")
	assert_false(panel.is_unsaved(first), "saved")
	assert_eq(panel.course_tree.message.text, "", "failure gone")
	assert_eq(_contents().size(), before.size(), "no copy left")


func test_hole_that_cannot_be_written() -> void:
	var panel := _project_panel()
	panel.hole = panel.course_list.courses[0].holes[0]
	_paint_corner(panel, TileKind.Type.WATER)
	var before := _contents()
	var reports := _fail_write(panel, 1)
	assert_ne(panel.save(panel.hole), OK)
	assert_eq(_contents(), before, "the file is as before")
	assert_true(panel.is_unsaved(panel.hole), "still unsaved")
	assert_eq(reports.size(), 1, "reported")
	assert_eq(panel.save_message.text, "\n".join(reports), "shown")


func test_file_that_cannot_be_copied_aside_is_not_written() -> void:
	var panel := _project_panel()
	var first := panel.course_list.courses[0]
	panel.rename_course(first, "Hills")
	var before := _contents()
	var reports := _fail_write(panel, 1)
	panel.copy_file = func(_from: String, to: String) -> Error:
		FileAccess.open(to, FileAccess.WRITE).store_string("[gd")
		return ERR_FILE_CANT_WRITE
	panel.save_courses()
	assert_eq(_contents(), before, "untouched, with no part of a copy left")
	assert_true(panel.is_unsaved(first), "still unsaved")
	assert_eq(reports.size(), 1, "reported")


func test_file_that_cannot_be_restored_names_its_copy() -> void:
	var panel := _project_panel()
	var first := panel.course_list.courses[0]
	var file := first.resource_path.get_file()
	var before := _contents()
	var reports := _fail_write(panel, 1)
	panel.rename_file = func(_from: String, _to: String) -> Error: return ERR_FILE_NO_PERMISSION
	panel.rename_course(first, "Hills")
	panel.save_courses()
	assert_eq(reports.size(), 2, "the failed write and the failed restore")
	assert_true(reports[-1].contains(first.resource_path + ".bak"), reports[-1])
	assert_eq(_contents()[file + ".bak"], before[file], "the copy has the last version")
	assert_eq(panel.course_tree.message.text, "\n".join(reports), "both shown")
	# The next save fails too, now with the damaged file in place. The good copy must survive it.
	_fail_write(panel, 1)
	panel.save_courses()
	assert_eq(_contents()[file + ".bak"], before[file], "the copy is not replaced by the damaged file")
	panel.rename_file = func(from: String, to: String) -> Error: return DirAccess.rename_absolute(from, to)
	_fail_write(panel, 1)
	panel.save_courses()
	assert_eq(_contents(), before, "once it can be restored, the file is as before, with no copy left")
	assert_eq(panel.save_courses(), PackedStringArray(), "and the next save works")
	assert_eq((_read(first.resource_path) as CourseData).course_name, "Hills")
	assert_eq(_contents().size(), before.size(), "no copy left")


func test_clean_hole_that_cannot_be_restored_becomes_unsaved() -> void:
	var panel := _project_panel()
	var hole := panel.course_list.courses[0].holes[0]
	panel.hole = hole
	var before := _contents()
	_fail_write(panel, 1)
	panel.rename_file = func(_from: String, _to: String) -> Error: return ERR_FILE_NO_PERMISSION
	assert_false(panel.is_unsaved(hole), "no edits")
	panel.save_button.pressed.emit()
	assert_true(panel.is_unsaved(hole), "its file is damaged, so it has to be saved again")
	assert_true(panel.view.unsaved, "shown")
	assert_true(panel.unsaved_status().contains(hole.resource_path), "closing asks")
	assert_eq(panel.save_all(), PackedStringArray(), "saving works again")
	assert_eq(_contents(), before, "file repaired, with no copy left")


func test_copies_from_before_are_neither_used_nor_replaced() -> void:
	# Left by an earlier session, or because it could not be removed after a save.
	var panel := _project_panel()
	var first := panel.course_list.courses[0]
	FileAccess.open(first.resource_path + ".bak", FileAccess.WRITE).store_string("older")
	var before := _contents()
	_fail_write(panel, 1)
	panel.rename_course(first, "Hills")
	panel.save_courses()
	assert_eq(_contents(), before, "a failed save restores the file as it was, not the older copy")
	assert_eq(panel.save_courses(), PackedStringArray(), "a save that works")
	assert_eq(_contents()[first.resource_path.get_file() + ".bak"], "older", "leaves it alone")
	assert_eq(_contents().size(), before.size(), "no other copy left")


# Creating a hole.

func test_new_hole_on_a_course() -> void:
	var panel := _project_panel()
	var first := panel.course_list.courses[0]
	var before := _contents()
	var changed: Array[String] = []
	panel.files_changed.connect(func(paths: PackedStringArray) -> void: changed.append_array(paths))
	assert_true(panel.create_hole(first), "created")
	var path := HOLES.path_join("hole_05.tres")
	var hole: HoleData = _read(path)
	assert_eq(hole.rows, CourseEdit.blank_rows(), "every tile rough")
	assert_eq(hole.par, 0)
	assert_eq(hole.hole_name, "New hole")
	assert_true(FileAccess.get_file_as_string(path).contains('"RRRRRRRRRR", "RRRRRRRRRR"'), "rows written out")
	var saved: CourseData = _read(first.resource_path)
	assert_eq(_hole_names(saved), ["A", "B", "C", "New hole"] as Array[String])
	assert_true(FileAccess.get_file_as_string(first.resource_path).contains(path), "a file of its own, not part of the course")
	assert_eq(changed, [path] as Array[String], "the editor is told")
	var after := _contents()
	for file in before:
		if file != first.resource_path.get_file():
			assert_eq(after[file], before[file], "%s unchanged" % file)
	assert_eq(after.size(), before.size() + 1, "one new file")


func test_new_hole_is_shown_with_its_problems() -> void:
	var panel := _project_panel()
	var first := panel.course_list.courses[0]
	var chosen: Array[HoleData] = []
	panel.hole_chosen.connect(func(hole: HoleData) -> void: chosen.append(hole))
	panel.create_hole(first)
	assert_true(panel.hole == first.holes[3], "shown")
	assert_eq(chosen, [first.holes[3]] as Array[HoleData], "selected in the editor too")
	assert_eq(panel.check_label.text, "par 0 is outside 3-5\nno tee (E)\n0 cups (H), expected 1")
	assert_false(panel.is_unsaved(panel.hole), "the hole is saved")
	assert_false(panel.is_unsaved(first), "the course is saved")


func test_new_hole_is_broken_until_drawn() -> void:
	var panel := _project_panel()
	var course := panel.course_list.courses[1]
	panel.create_hole(course)
	var hole: HoleData = (_read(course.resource_path) as CourseData).holes[1]
	# What tests/test_courses.gd fails for.
	assert_eq(HoleCheck.problems(hole), ["par 0 is outside 3-5", "no tee (E)", "0 cups (H), expected 1"] as Array[String])
	var rows := panel.hole.rows
	rows[0] = "EGHGRRRRRR"
	panel.hole.rows = rows
	panel.par_buttons[3].pressed.emit()
	assert_eq(panel.save(panel.hole), OK)
	hole = (_read(course.resource_path) as CourseData).holes[1]
	assert_eq(HoleCheck.problems(hole), [] as Array[String], "passes once drawn")


func test_creating_a_hole_on_a_course_with_unsaved_edits() -> void:
	var panel := _project_panel()
	var first := panel.course_list.courses[0]
	panel.move_hole(first, first.holes[0], 1)
	panel.create_hole(first)
	var saved: CourseData = _read(first.resource_path)
	assert_eq(_hole_names(saved), ["B", "A", "C", "New hole"] as Array[String])
	assert_false(panel.is_unsaved(first))


func test_undo_after_creating_a_hole() -> void:
	var panel := _project_panel()
	var first := panel.course_list.courses[0]
	panel.move_hole(first, first.holes[2], -1)
	panel.create_hole(first)
	assert_eq(_history(panel).get_history_count(), 1, "creating is no step")
	_history(panel).undo()
	assert_eq(_hole_names(first), ["A", "B", "C", "New hole"] as Array[String])
	_history(panel).redo()
	assert_eq(_hole_names(first), ["A", "C", "B", "New hole"] as Array[String])


func test_creating_a_hole_fails() -> void:
	var failed_files := ["hole_05.tres", "course_01.tres"]
	for i in failed_files.size():
		var panel := _project_panel()
		var first := panel.course_list.courses[0]
		panel.hole = first.holes[0]
		# An unsaved edit before it, which must survive.
		panel.rename_course(first, "Hills")
		var before := _contents()
		var reports := _fail_write(panel, i + 1)
		assert_false(panel.create_hole(first), "%s fails" % failed_files[i])
		assert_eq(_contents(), before, "%s fails: files as before" % failed_files[i])
		assert_eq(_hole_names(first), ["A", "B", "C"] as Array[String], "holes as before")
		assert_true(panel.is_unsaved(first), "still unsaved")
		assert_true(panel.hole == first.holes[0], "the same hole shown")
		_assert_one_failure(panel, reports, failed_files[i])
		assert_true(panel.create_hole(first), "works the next time")
		assert_eq(first.holes[3].resource_path.get_file(), "hole_05.tres", "under the same file name")
		assert_eq(panel.course_tree.message.text, "", "failure gone")
		# Lets go of the created hole, so the next round gets its file name.
		panel.free()


func test_creating_a_hole_fails_and_its_file_stays() -> void:
	var panel := _project_panel()
	var reports := _fail_write(panel, 2)
	panel.remove_file = func(_path: String) -> Error: return ERR_FILE_NO_PERMISSION
	assert_false(panel.create_hole(panel.course_list.courses[0]))
	assert_eq(reports.size(), 2, "the failed write and the failed removal")
	assert_true(reports[-1].contains(HOLES.path_join("hole_05.tres")), reports[-1])
	assert_eq(panel.course_tree.message.text, "\n".join(reports), "both shown")


func test_creating_a_hole_fails_and_the_course_cannot_be_restored() -> void:
	var panel := _project_panel()
	var first := panel.course_list.courses[0]
	var before := _contents()
	_fail_write(panel, 2)
	panel.rename_file = func(_from: String, _to: String) -> Error: return ERR_FILE_NO_PERMISSION
	assert_false(panel.create_hole(first))
	assert_true(panel.is_unsaved(first), "its file is damaged, so it has to be saved again")
	assert_true(panel.unsaved_status().contains(first.resource_path), "closing asks")
	assert_eq(panel.save_all(), PackedStringArray(), "saving works again")
	assert_eq(_hole_names(_read(first.resource_path) as CourseData), ["A", "B", "C"] as Array[String], "file repaired")
	assert_eq(_contents().size(), before.size(), "no copy left")


# Creating a course.

func test_new_course() -> void:
	var panel := _project_panel()
	var before := _contents()
	assert_true(panel.create_course(" Lakeside "), "created")
	var saved: CourseList = _read(LIST)
	assert_eq(_state(saved), "First: A, B, C | Second: D | Lakeside: New hole")
	assert_eq(saved.courses[2].holes[0].rows, CourseEdit.blank_rows(), "a blank hole")
	var after := _contents()
	for file in before:
		if file != LIST.get_file():
			assert_eq(after[file], before[file], "%s unchanged" % file)
	assert_true(after.has("course_03.tres") and after.has("hole_05.tres"), "the next free names")
	assert_eq(after.size(), before.size() + 2, "two new files")
	assert_true(panel.hole == panel.course_list.courses[2].holes[0], "its hole is shown")
	assert_eq(panel.unsaved_status(), "", "nothing unsaved")


func test_new_course_with_an_empty_name() -> void:
	var panel := _project_panel()
	var before := _contents()
	assert_false(panel.create_course(""), "empty")
	assert_false(panel.create_course("   "), "only spaces")
	assert_eq(_contents(), before, "no file written")
	assert_eq(panel.course_list.courses.size(), 2, "no course created")


func test_creating_a_course_on_a_list_with_unsaved_edits() -> void:
	var panel := _project_panel()
	panel.move_course(panel.course_list.courses[0], 1)
	panel.create_course("Lakeside")
	var saved: CourseList = _read(LIST)
	assert_eq(_course_names(saved), ["Second", "First", "Lakeside"] as Array[String])
	assert_false(panel.is_unsaved(panel.course_list))


func test_undo_after_creating_a_course() -> void:
	var panel := _project_panel()
	var hole := panel.course_list.courses[0].holes[0]
	panel.hole = hole
	_paint_corner(panel, TileKind.Type.WATER)
	panel.create_course("Lakeside")
	var files := _contents()
	_history(panel).undo()
	assert_eq(hole.rows[0], "EF", "the painting is undone")
	assert_eq(_course_names(panel.course_list), ["First", "Second", "Lakeside"] as Array[String], "the course stays")
	assert_eq(_contents(), files, "its files stay")


func test_creating_a_course_fails() -> void:
	var failed_files := ["hole_05.tres", "course_03.tres", "course_list.tres"]
	for i in failed_files.size():
		var panel := _project_panel()
		var before := _contents()
		var reports := _fail_write(panel, i + 1)
		assert_false(panel.create_course("Lakeside"), "%s fails" % failed_files[i])
		assert_eq(_contents(), before, "%s fails: files as before" % failed_files[i])
		assert_eq(_course_names(panel.course_list), ["First", "Second"] as Array[String], "courses as before")
		assert_false(panel.is_unsaved(panel.course_list), "the list is not unsaved")
		_assert_one_failure(panel, reports, failed_files[i])


## The courses and their holes in one line, to compare.
func _state(list: CourseList) -> String:
	var courses := PackedStringArray()
	for course in list.courses:
		courses.append("%s: %s" % [course.course_name, ", ".join(_hole_names(course))])
	return " | ".join(courses)


## Makes the panel's write number `failing` (from 1) fail after writing part of the file, as on a full disk, and
## returns the list its failure reports are added to instead of being logged.
func _fail_write(panel: HolePanel, failing: int) -> Array[String]:
	var reports: Array[String] = []
	var writes := [0]
	panel.write_file = func(resource: Resource, path: String) -> Error:
		writes[0] += 1
		if writes[0] != failing:
			return ResourceSaver.save(resource, path)
		FileAccess.open(path, FileAccess.WRITE).store_string("[gd_resource")
		return ERR_FILE_CANT_WRITE
	panel.report_failure = func(failure: String) -> void: reports.append(failure)
	return reports


## The panel shows and reported that writing `file` failed, and nothing else.
func _assert_one_failure(panel: HolePanel, reports: Array[String], file: String) -> void:
	assert_eq(reports.size(), 1, "one failure reported for %s" % file)
	var report := "" if reports.is_empty() else reports[0]
	assert_true(report.contains(file) and report.contains(error_string(ERR_FILE_CANT_WRITE)), report)
	assert_eq(panel.course_tree.message.text, report, "shown")
