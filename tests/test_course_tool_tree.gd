extends "res://tests/course_tool_project.gd"
## The course tool's list of courses: what it shows, choosing, and its buttons (openspec/specs/course-tool).
## How it looks in the editor is checked by hand.


## Chooses the line with this text, as a click would.
func _click(panel: HolePanel, text: String) -> void:
	var index := panel.course_tree.shown_texts().find(text)
	assert_true(index >= 0, "'%s' is in %s" % [text, panel.course_tree.shown_texts()])
	if index >= 0:
		panel.course_tree._items[index].select(0)


func test_courses_in_playing_order() -> void:
	var panel := _project_panel()
	assert_eq(panel.course_tree.shown_texts(),
			PackedStringArray(["First", "1  A", "2  B", "3  C", "Second", "1  D"]))
	assert_eq(panel.course_tree.heading.text, "Courses")


func test_choosing_a_hole() -> void:
	var panel := _project_panel()
	var chosen: Array[HoleData] = []
	panel.hole_chosen.connect(func(hole: HoleData) -> void: chosen.append(hole))
	_click(panel, "2  B")
	var hole := panel.course_list.courses[0].holes[1]
	assert_true(panel.hole == hole and panel.view.hole == hole, "shown")
	assert_eq(chosen, [hole] as Array[HoleData], "selected in the editor, once")
	assert_eq(panel.course_tree.marked_texts(), PackedStringArray(["2  B"]))
	_click(panel, "Second")
	assert_true(panel.hole == hole, "choosing a course keeps the hole shown")
	assert_eq(panel.course_tree.marked_texts(), PackedStringArray(["2  B"]), "and marked")
	assert_eq(chosen.size(), 1, "no hole chosen")


func test_hole_selected_in_the_editor() -> void:
	var panel := _project_panel()
	var course_tree := panel.course_tree
	var chosen: Array[HoleData] = []
	panel.hole_chosen.connect(func(hole: HoleData) -> void: chosen.append(hole))
	panel.hole = panel.course_list.courses[1].holes[0]
	assert_eq(course_tree.marked_texts(), PackedStringArray(["1  D"]))
	assert_eq(course_tree.tree.get_selected().get_text(0), "1  D", "chosen for the buttons too")
	var draft := _hole("Draft", 5)
	panel.hole = draft
	assert_true(panel.view.hole == draft, "the draft is shown")
	assert_eq(course_tree.marked_texts(), PackedStringArray(), "no hole marked")
	assert_true(course_tree.chosen_hole() == null, "no hole chosen")
	assert_eq(chosen, [] as Array[HoleData], "nothing sent back to the editor")


func test_hole_shown_before_the_courses_are_loaded() -> void:
	var panel := _project_panel()
	var list := panel.course_list
	panel.course_list = null
	panel.hole = list.courses[0].holes[2]
	panel.course_list = list
	assert_eq(panel.course_tree.marked_texts(), PackedStringArray(["3  C"]))


func test_courses_changed_elsewhere() -> void:
	var panel := _project_panel()
	var course_tree := panel.course_tree
	var first := panel.course_list.courses[0]
	first.course_name = "Hills"
	assert_eq(course_tree.shown_texts()[0], "Hills", "course name")
	first.holes[0].hole_name = "Opening"
	assert_eq(course_tree.shown_texts()[1], "1  Opening", "hole name")
	var draft := _hole("Draft", 5)
	first.holes = [draft, first.holes[0]]
	assert_eq(course_tree.shown_texts(),
			PackedStringArray(["Hills", "1  Draft", "2  Opening", "Second", "1  D"]), "holes")
	draft.hole_name = "New one"
	assert_eq(course_tree.shown_texts()[1], "1  New one", "a hole added elsewhere is followed too")
	panel.course_list.courses = [panel.course_list.courses[1]]
	assert_eq(course_tree.shown_texts(), PackedStringArray(["Second", "1  D"]), "courses")


func test_missing_entries_are_shown() -> void:
	var panel := _project_panel()
	var second := panel.course_list.courses[1]
	second.holes = [null, second.holes[0]]
	panel.course_list.courses = [null, second]
	assert_eq(panel.course_tree.shown_texts(),
			PackedStringArray(["(missing course)", "Second", "1  (missing hole)", "2  D"]))


func test_course_twice_in_the_list() -> void:
	# The course tests fail for such a list, but the tool shows it. Following a course twice would log an error.
	var panel := _project_panel()
	var list := panel.course_list
	var second := list.courses[1]
	panel.course_list = null
	list.courses = [second, second]
	panel.course_list = list
	assert_eq(panel.course_tree.shown_texts(), PackedStringArray(["Second", "1  D", "Second", "1  D"]), "both shown")
	second.course_name = "Lakes"
	assert_eq(panel.course_tree.shown_texts(), PackedStringArray(["Lakes", "1  D", "Lakes", "1  D"]), "both follow")
	list.courses = [second]
	assert_eq(panel.course_tree.shown_texts(), PackedStringArray(["Lakes", "1  D"]), "one taken out")
	second.course_name = "Hills"
	assert_eq(panel.course_tree.shown_texts(), PackedStringArray(["Hills", "1  D"]), "still followed")
	list.courses = []
	assert_false(second.changed.is_connected(panel.course_tree.refresh), "let go of")


func test_no_course_list() -> void:
	var panel := _project_panel()
	panel.course_list_path = COURSES.path_join("none.tres")
	panel.load_course_list()
	_assert_no_list(panel)
	# A file that is not a course list.
	panel.course_list_path = HOLES.path_join("hole_01.tres")
	panel.load_course_list()
	_assert_no_list(panel)
	panel.hole = load(HOLES.path_join("hole_01.tres"))
	_paint_corner(panel, TileKind.Type.WATER)
	assert_eq(panel.hole.rows[0], "WF", "holes can still be edited")
	panel.course_list_path = LIST
	panel.load_course_list()
	assert_true(panel.course_tree.tree.visible, "a list found later is shown")
	assert_eq(panel.course_tree.shown_texts()[0], "First")


func _assert_no_list(panel: HolePanel) -> void:
	var course_tree := panel.course_tree
	assert_true(panel.course_list == null, "no list")
	assert_false(course_tree.tree.visible, "no courses shown")
	assert_true(course_tree.no_list_label.visible, "says so")
	assert_eq(course_tree.no_list_label.text, "No course list at " + panel.course_list_path)
	for button: BaseButton in [course_tree.up_button, course_tree.down_button, course_tree.remove_button,
			course_tree.new_hole_button, course_tree.add_draft_button, course_tree.new_course_button,
			course_tree.save_button]:
		assert_true(button.disabled, "a button is disabled")


func test_unsaved_marks() -> void:
	var panel := _project_panel()
	var first := panel.course_list.courses[0]
	_click(panel, "1  A")
	_paint_corner(panel, TileKind.Type.WATER)
	assert_eq(panel.course_tree.shown_texts()[1], "1  A *", "hole")
	panel.rename_course(first, "Hills")
	assert_eq(panel.course_tree.shown_texts()[0], "Hills *", "course")
	panel.move_course(first, 1)
	assert_eq(panel.course_tree.heading.text, "Courses *", "list")
	panel.save_all()
	assert_eq(panel.course_tree.heading.text, "Courses", "list saved")
	assert_eq(panel.course_tree.shown_texts(),
			PackedStringArray(["Second", "1  D", "Hills", "1  A", "2  B", "3  C"]), "courses and holes saved")


func test_moving_with_the_buttons() -> void:
	var panel := _project_panel()
	var course_tree := panel.course_tree
	assert_true(course_tree.up_button.disabled and course_tree.down_button.disabled, "nothing chosen")
	_click(panel, "1  A")
	assert_true(course_tree.up_button.disabled, "first hole up")
	course_tree.down_button.pressed.emit()
	assert_eq(course_tree.shown_texts().slice(0, 4), PackedStringArray(["First *", "1  B", "2  A", "3  C"]))
	assert_eq(course_tree.tree.get_selected().get_text(0), "2  A", "still chosen after moving")
	course_tree.down_button.pressed.emit()
	assert_true(course_tree.down_button.disabled, "last hole down")
	_click(panel, "Second")
	assert_true(course_tree.down_button.disabled, "last course down")
	course_tree.up_button.pressed.emit()
	assert_eq(_course_names(panel.course_list), ["Second", "First"] as Array[String])
	assert_true(course_tree.up_button.disabled, "first course up")


func test_removing_and_adding_with_the_buttons() -> void:
	var panel := _project_panel()
	var course_tree := panel.course_tree
	_click(panel, "1  D")
	assert_true(course_tree.remove_button.disabled, "the last hole of a course")
	_click(panel, "First")
	assert_true(course_tree.remove_button.disabled, "a course")
	_click(panel, "2  B")
	course_tree.remove_button.pressed.emit()
	assert_eq(_hole_names(panel.course_list.courses[0]), ["A", "C"] as Array[String])
	assert_eq(panel.hole.hole_name, "B", "still shown, as a draft")
	assert_eq(course_tree.tree.get_selected().get_text(0), "First *", "its course stays chosen")
	_click(panel, "Second")
	var popup := course_tree.add_draft_button.get_popup()
	course_tree.add_draft_button.about_to_popup.emit()
	assert_eq(popup.item_count, 1, "only the draft offered")
	assert_eq(popup.get_item_text(0), "B (hole_02.tres)")
	popup.index_pressed.emit(0)
	assert_eq(_hole_names(panel.course_list.courses[1]), ["D", "B"] as Array[String])
	assert_eq(course_tree.marked_texts(), PackedStringArray(["2  B"]), "marked again")
	course_tree.add_draft_button.about_to_popup.emit()
	assert_eq(popup.get_item_text(0), "No drafts")
	assert_true(popup.is_item_disabled(0), "nothing to choose")


func test_creating_with_the_buttons() -> void:
	var panel := _project_panel()
	var course_tree := panel.course_tree
	assert_true(course_tree.new_hole_button.disabled, "no course chosen")
	_click(panel, "Second")
	course_tree.new_hole_button.pressed.emit()
	assert_eq(course_tree.marked_texts(), PackedStringArray(["2  New hole"]))
	course_tree.new_course_button.pressed.emit()
	assert_true(course_tree.new_course_dialog.get_ok_button().disabled, "a name is needed")
	course_tree.new_course_name.text = "Lakeside"
	course_tree.new_course_name.text_changed.emit("Lakeside")
	assert_false(course_tree.new_course_dialog.get_ok_button().disabled, "with a name")
	course_tree.new_course_dialog.get_ok_button().pressed.emit()
	assert_eq(_course_names(panel.course_list), ["First", "Second", "Lakeside"] as Array[String])
	assert_true(course_tree.chosen_course() == panel.course_list.courses[2], "the new course is chosen")


func test_renaming_in_the_field() -> void:
	var panel := _project_panel()
	var name_edit := panel.course_tree.name_edit
	assert_false(name_edit.editable, "no course chosen")
	_click(panel, "2  B")
	assert_eq(name_edit.text, "First", "the course of the chosen hole")
	name_edit.text = "Hills"
	name_edit.text_submitted.emit("Hills")
	assert_eq(panel.course_list.courses[0].course_name, "Hills")
	name_edit.focus_exited.emit()
	assert_eq(_history(panel).get_history_count(), 1, "leaving the field afterwards is no second step")
	name_edit.text = " "
	name_edit.focus_exited.emit()
	assert_eq(panel.course_list.courses[0].course_name, "Hills", "an empty name is not taken")
	assert_eq(name_edit.text, "Hills", "and the field shows the name again")
	_history(panel).undo()
	assert_eq(name_edit.text, "First", "follows undo")


func test_name_still_being_typed_counts_as_unsaved() -> void:
	var panel := _project_panel()
	_click(panel, "First")
	panel.course_tree.name_edit.text = "Hills"
	assert_true(panel.unsaved_status().contains("course_01.tres"), "closing asks")
	panel.course_tree.name_edit.text = "High hills"
	panel.save_all()
	assert_eq((_read(COURSES.path_join("course_01.tres")) as CourseData).course_name, "High hills", "and saving takes it")


func test_folded_courses_stay_folded() -> void:
	var panel := _project_panel()
	var course_tree := panel.course_tree
	course_tree._items[0].collapsed = true
	panel.rename_course(panel.course_list.courses[1], "Lakes")
	assert_true(course_tree._items[0].collapsed, "still folded after an edit")
	panel.hole = panel.course_list.courses[0].holes[0]
	assert_false(course_tree._items[0].collapsed, "unfolded to show the chosen hole")
