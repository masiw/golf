extends "res://tests/gd_test.gd"
## The course tool's panel: palette, resize and par buttons, unsaved marks and saving
## (openspec/specs/course-tool). The editor's own save and quit are checked by hand.

const HolePanel := preload("res://addons/course_tool/hole_panel.gd")
const HoleEdit := preload("res://addons/course_tool/hole_edit.gd")
const SAVE_PATH := "user://test_course_tool_panel_hole.tres"


func _hole(hole_name: String, rows: Array[String], par := 4) -> HoleData:
	var hole := HoleData.new()
	hole.hole_name = hole_name
	hole.par = par
	hole.rows = PackedStringArray(rows)
	return hole


func _panel(hole: HoleData) -> HolePanel:
	var panel: HolePanel = add_node(HolePanel.new())
	panel.hole = hole
	return panel


## Paints one cell through the view, as a click would.
func _paint(panel: HolePanel, cell: Vector2i, type: TileKind.Type) -> void:
	panel.palette_buttons[type].pressed.emit()
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = panel.view.cell_center(cell)
	panel.view._gui_input(event)
	event.pressed = false
	panel.view._gui_input(event)


## Paints a stroke through the view: press on the first cell, move through the others, release on the last.
func _stroke(panel: HolePanel, cells: Array[Vector2i], type: TileKind.Type, release := true) -> void:
	panel.palette_buttons[type].pressed.emit()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = panel.view.cell_center(cells[0])
	panel.view._gui_input(press)
	for cell in cells.slice(1):
		var motion := InputEventMouseMotion.new()
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		motion.position = panel.view.cell_center(cell)
		panel.view._gui_input(motion)
	if release:
		var up := InputEventMouseButton.new()
		up.button_index = MOUSE_BUTTON_LEFT
		up.position = panel.view.cell_center(cells[-1])
		panel.view._gui_input(up)


## The panel's own undo history, which the tests undo and redo through.
func _history(panel: HolePanel) -> UndoRedo:
	return panel.undo_redo as UndoRedo


func test_every_tile_type_in_the_palette() -> void:
	var panel := _panel(_hole("Hole", ["RR"]))
	var pressed := 0
	for type: TileKind.Type in TileKind.NAMES:
		assert_true(panel.palette_buttons.has(type), TileKind.NAMES[type])
	for type in panel.palette_buttons:
		if panel.palette_buttons[type].button_pressed:
			pressed += 1
			assert_eq(panel.view.paint_type, type, "the selected type paints")
	assert_eq(panel.palette_buttons.size(), TileKind.NAMES.size())
	assert_eq(pressed, 1, "one type selected")
	panel.palette_buttons[TileKind.Type.WATER].pressed.emit()
	assert_eq(panel.view.paint_type, TileKind.Type.WATER)


func test_painting_through_the_panel() -> void:
	var hole := _hole("Hole", ["RRR"])
	var panel := _panel(hole)
	_paint(panel, Vector2i(2, 0), TileKind.Type.TREES)
	assert_eq(hole.rows, PackedStringArray(["RRT"]))


func test_resize_buttons_change_the_hole() -> void:
	var hole := _hole("Hole", ["EF", "GH"])
	var panel := _panel(hole)
	var expected := {
		&"add_top": ["RR", "EF", "GH"], &"remove_top": ["GH"],
		&"add_bottom": ["EF", "GH", "RR"], &"remove_bottom": ["EF"],
		&"add_left": ["REF", "RGH"], &"remove_left": ["F", "H"],
		&"add_right": ["EFR", "GHR"], &"remove_right": ["E", "G"],
	}
	assert_eq(panel.resize_buttons.size(), expected.size())
	for key: StringName in expected:
		hole.rows = PackedStringArray(["EF", "GH"])
		assert_false(panel.resize_buttons[key].disabled, "%s enabled" % key)
		panel.resize_buttons[key].pressed.emit()
		assert_eq(hole.rows, PackedStringArray(expected[key]), String(key))


func test_resize_buttons_disabled_at_the_limits() -> void:
	var hole := _hole("Hole", ["R"])
	var panel := _panel(hole)
	for key in [&"remove_top", &"remove_bottom", &"remove_left", &"remove_right"]:
		assert_true(panel.resize_buttons[key].disabled, "%s disabled at 1 × 1" % key)
		panel.resize_buttons[key].pressed.emit()
	assert_eq(hole.rows, PackedStringArray(["R"]), "still 1 × 1")
	assert_false(panel.is_unsaved(hole), "nothing changed")
	var rows := PackedStringArray()
	for y in HoleEdit.MAX_SIZE.y:
		rows.append("R".repeat(HoleEdit.MAX_SIZE.x))
	hole.rows = rows
	for key in [&"add_top", &"add_bottom", &"add_left", &"add_right"]:
		assert_true(panel.resize_buttons[key].disabled, "%s disabled at the largest size" % key)
	for key in [&"remove_top", &"remove_bottom", &"remove_left", &"remove_right"]:
		assert_false(panel.resize_buttons[key].disabled, "%s enabled at the largest size" % key)
	hole.rows = PackedStringArray()
	panel.resize_buttons[&"add_left"].pressed.emit()
	assert_eq(hole.rows, PackedStringArray(["R"]), "no rows become one rough tile")


func test_choosing_par() -> void:
	var hole := _hole("Hole", ["R"], 4)
	var panel := _panel(hole)
	assert_eq(panel.par_label.text, "Par 4")
	assert_true(panel.par_buttons[4].button_pressed, "par 4 chosen")
	panel.par_buttons[5].pressed.emit()
	assert_eq(hole.par, 5)
	assert_true(panel.is_unsaved(hole), "marked unsaved")
	assert_eq(panel.par_label.text, "Par 5")
	for par in panel.par_buttons:
		assert_eq(panel.par_buttons[par].button_pressed, par == 5, "par %d chosen" % par)


func test_par_outside_the_range() -> void:
	var hole := _hole("Hole", ["R"], 0)
	var panel := _panel(hole)
	assert_eq(panel.par_label.text, "Par 0")
	for par in panel.par_buttons:
		assert_false(panel.par_buttons[par].button_pressed, "par %d not chosen" % par)
	assert_eq(hole.par, 0)
	assert_false(panel.is_unsaved(hole))


func test_edits_mark_the_hole_unsaved() -> void:
	var painted := _hole("Painted", ["RR"])
	var panel := _panel(painted)
	assert_false(panel.is_unsaved(painted), "not unsaved when shown")
	assert_false(panel.view.unsaved, "title not marked")
	_paint(panel, Vector2i(0, 0), TileKind.Type.BUNKER)
	assert_true(panel.is_unsaved(painted), "after painting")
	assert_true(panel.view.unsaved, "title marked")

	var resized := _hole("Resized", ["RR"])
	panel.hole = resized
	panel.resize_buttons[&"add_bottom"].pressed.emit()
	assert_true(panel.is_unsaved(resized), "after resizing")

	var par_set := _hole("Par", ["RR"], 3)
	panel.hole = par_set
	panel.par_buttons[4].pressed.emit()
	assert_true(panel.is_unsaved(par_set), "after setting par")


func test_painting_the_same_type_does_not_mark_unsaved() -> void:
	var hole := _hole("Hole", ["RFR"])
	var panel := _panel(hole)
	_paint(panel, Vector2i(1, 0), TileKind.Type.FAIRWAY)
	panel.par_buttons[4].pressed.emit()
	assert_false(panel.is_unsaved(hole))


func test_unsaved_mark_stays_with_its_hole() -> void:
	var first := _hole("First", ["RR"])
	var second := _hole("Second", ["RR"])
	var panel := _panel(first)
	_paint(panel, Vector2i(0, 0), TileKind.Type.GREEN)
	panel.hole = second
	assert_false(panel.is_unsaved(second), "the other hole")
	assert_false(panel.view.unsaved, "the other hole's title")
	panel.hole = first
	assert_true(panel.is_unsaved(first), "the first hole")
	assert_true(panel.view.unsaved, "the first hole's title")


func test_hole_without_a_file_of_its_own() -> void:
	var hole := _hole("Hole", ["RR"])
	var panel := _panel(hole)
	assert_false(panel.can_save(hole), "no path")
	assert_true(panel.save_button.disabled, "no Save for a hole without a path")
	_paint(panel, Vector2i(0, 0), TileKind.Type.GREEN)
	assert_eq(hole.rows, PackedStringArray(["GR"]), "can be edited")
	assert_true(panel.save_button.disabled, "still no Save after an edit")
	assert_eq(panel.save(hole), ERR_FILE_BAD_PATH)
	var status := panel.unsaved_status()
	assert_true(status.contains("Hole") and status.contains("cannot save"), "closing warns, by name: %s" % status)
	assert_false(status.contains("Save changes"), "not offered for saving")
	var embedded := _hole("Embedded", ["RR"])
	embedded.resource_path = "res://courses/course_01.tres::HoleData_1"
	assert_false(panel.can_save(embedded), "part of another file")


func test_saving_a_hole() -> void:
	var hole := _hole("Saved", ["RRR", "RRR"], 4)
	hole.take_over_path(SAVE_PATH)
	var panel := _panel(hole)
	assert_true(panel.can_save(hole))
	assert_false(panel.save_button.disabled, "Save offered")
	_paint(panel, Vector2i(1, 1), TileKind.Type.HOLE)
	panel.resize_buttons[&"add_top"].pressed.emit()
	panel.par_buttons[3].pressed.emit()
	assert_true(panel.unsaved_status().contains("Save changes to these holes and courses before closing?\n" + SAVE_PATH),
			"closing asks to save it")
	panel.save_button.pressed.emit()
	var saved: HoleData = ResourceLoader.load(SAVE_PATH, "", ResourceLoader.CACHE_MODE_IGNORE)
	DirAccess.remove_absolute(SAVE_PATH)
	assert_true(saved != null, "file read back")
	if saved != null:
		assert_eq(saved.rows, PackedStringArray(["RRR", "RRR", "RHR"]), "edited tiles")
		assert_eq(saved.par, 3, "edited par")
		assert_eq(saved.hole_name, "Saved")
	assert_false(panel.is_unsaved(hole), "no longer unsaved")
	assert_false(panel.view.unsaved, "title no longer marked")
	assert_eq(panel.save_message.text, "", "no failure shown")


func test_save_all() -> void:
	var hole := _hole("Saved", ["RR"])
	hole.take_over_path(SAVE_PATH)
	var unsaveable := _hole("No file", ["RR"])
	var panel := _panel(unsaveable)
	_paint(panel, Vector2i(0, 0), TileKind.Type.GREEN)
	panel.hole = hole
	_paint(panel, Vector2i(1, 0), TileKind.Type.BUNKER)
	panel.save_message.text = "Could not save an earlier hole"
	assert_eq(panel.save_all(), PackedStringArray(), "no failures")
	assert_eq(panel.save_message.text, "", "the message lists this save's failures: none")
	var saved: HoleData = ResourceLoader.load(SAVE_PATH, "", ResourceLoader.CACHE_MODE_IGNORE)
	DirAccess.remove_absolute(SAVE_PATH)
	assert_true(saved != null and saved.rows == PackedStringArray(["RB"]), "saved")
	assert_false(panel.is_unsaved(hole), "saved hole no longer unsaved")
	assert_true(panel.is_unsaved(unsaveable), "a hole without a file stays unsaved")


func test_resize_buttons_sit_around_the_grid() -> void:
	var hole := _hole("Hole", ["RRRR", "RRRR", "RRRR"])
	var panel := _panel(hole)
	# The containers lay out deferred, after the frame starts.
	assert_true(await wait_until(func() -> bool: return panel.view.size.x > 0.0), "view laid out")
	for i in 2:
		var grid := panel.view.grid_rect()
		assert_true(grid.size.x > 0.0 and grid.size.y > 0.0, "grid drawn")
		var bars := panel.resize_bars
		var top := Rect2(bars[&"top"].position, bars[&"top"].size)
		var bottom := Rect2(bars[&"bottom"].position, bars[&"bottom"].size)
		var left := Rect2(bars[&"left"].position, bars[&"left"].size)
		var right := Rect2(bars[&"right"].position, bars[&"right"].size)
		assert_true(top.end.y <= grid.position.y, "top buttons above the grid")
		assert_true(bottom.position.y >= grid.end.y, "bottom buttons below the grid")
		assert_true(left.end.x <= grid.position.x, "left buttons left of the grid")
		assert_true(right.position.x >= grid.end.x, "right buttons right of the grid")
		assert_true(top.position.x > grid.position.x and top.end.x < grid.end.x, "top buttons over the grid")
		assert_true(left.position.y > grid.position.y and left.end.y < grid.end.y, "left buttons beside the grid")
		for rect in [top, bottom, left, right]:
			assert_true(Rect2(Vector2.ZERO, panel.view.size).encloses(rect), "inside the view")
		# Again after the grid changed shape: the buttons follow it.
		panel.resize_buttons[&"add_right"].pressed.emit()
		panel.resize_buttons[&"add_right"].pressed.emit()
	assert_true(panel.palette_buttons[TileKind.Type.TEE].get_global_rect().end.x <= panel.view.get_global_rect().position.x,
			"palette left of the hole")


func test_closing_warns_about_every_unsaved_hole() -> void:
	var panel := _panel(_hole("Clean", ["RR"]))
	assert_eq(panel.unsaved_status(), "", "no warning with nothing unsaved")
	var embedded := _hole("Embedded", ["RR"])
	embedded.resource_path = "res://courses/course_01.tres::HoleData_1"
	panel.hole = embedded
	_paint(panel, Vector2i(0, 0), TileKind.Type.GREEN)
	var status := panel.unsaved_status()
	assert_true(status.contains("cannot save"), "warns about a hole the tool cannot save: %s" % status)
	assert_true(status.contains(embedded.resource_path), "named by its path")
	var with_file := _hole("With file", ["RR"])
	with_file.take_over_path(SAVE_PATH)
	panel.hole = with_file
	_paint(panel, Vector2i(1, 0), TileKind.Type.GREEN)
	status = panel.unsaved_status()
	assert_true(status.contains("Save changes to these holes and courses before closing?\n" + SAVE_PATH), "asks to save: %s" % status)
	assert_true(status.contains(embedded.resource_path), "still names the embedded hole")
	panel.save_all()
	DirAccess.remove_absolute(SAVE_PATH)
	status = panel.unsaved_status()
	assert_false(status.contains(SAVE_PATH), "saved hole no longer listed")
	assert_true(status.contains(embedded.resource_path), "the embedded hole is still unsaved")


func test_save_failure_message() -> void:
	assert_eq(HolePanel.save_failure("res://holes/hole_01.tres", ERR_FILE_CANT_WRITE),
			"Could not save res://holes/hole_01.tres: %s" % error_string(ERR_FILE_CANT_WRITE))


# Undoing and redoing edits, through the panel's own history (the editor's is checked by hand).

func test_undoing_a_stroke() -> void:
	var hole := _hole("Hole", ["RRRR", "RRRR", "RRRR"])
	var panel := _panel(hole)
	_stroke(panel, [Vector2i(0, 0), Vector2i(2, 2), Vector2i(3, 2)], TileKind.Type.BUNKER)
	assert_eq(hole.rows, PackedStringArray(["BRRR", "RBRR", "RRBB"]), "painted")
	assert_eq(_history(panel).get_history_count(), 1, "one step for the stroke")
	_history(panel).undo()
	assert_eq(hole.rows, PackedStringArray(["RRRR", "RRRR", "RRRR"]), "every cell back, no other changed")


func test_redoing_a_stroke() -> void:
	var hole := _hole("Hole", ["RRR", "RRR"])
	var panel := _panel(hole)
	_stroke(panel, [Vector2i(0, 1), Vector2i(2, 1)], TileKind.Type.WATER)
	_history(panel).undo()
	_history(panel).redo()
	assert_eq(hole.rows, PackedStringArray(["RRR", "WWW"]), "the stroke again")


func test_undoing_a_resize() -> void:
	var hole := _hole("Hole", ["EF", "GH"])
	var panel := _panel(hole)
	panel.resize_buttons[&"add_top"].pressed.emit()
	assert_eq(_history(panel).get_history_count(), 1, "one step")
	_history(panel).undo()
	assert_eq(hole.rows, PackedStringArray(["EF", "GH"]), "rows as before")
	_history(panel).redo()
	assert_eq(hole.rows, PackedStringArray(["RR", "EF", "GH"]), "redone")


func test_undoing_par() -> void:
	var hole := _hole("Hole", ["R"], 4)
	var panel := _panel(hole)
	panel.par_buttons[5].pressed.emit()
	_history(panel).undo()
	assert_eq(hole.par, 4)
	assert_eq(panel.par_label.text, "Par 4", "par shown")
	for par in panel.par_buttons:
		assert_eq(panel.par_buttons[par].button_pressed, par == 4, "par %d chosen" % par)


func test_several_edits_undo_in_reverse_order() -> void:
	var hole := _hole("Hole", ["RRR", "RRR"], 4)
	var panel := _panel(hole)
	_stroke(panel, [Vector2i(0, 0), Vector2i(1, 0)], TileKind.Type.GREEN)
	_stroke(panel, [Vector2i(2, 1)], TileKind.Type.ROUGH)
	panel.resize_buttons[&"add_right"].pressed.emit()
	panel.par_buttons[3].pressed.emit()
	assert_eq(_history(panel).get_history_count(), 3, "painting a cell with its own type adds no step")
	_history(panel).undo()
	assert_eq(hole.par, 4, "par first")
	assert_eq(hole.rows, PackedStringArray(["GGRR", "RRRR"]), "the column still there")
	_history(panel).undo()
	assert_eq(hole.rows, PackedStringArray(["GGR", "RRR"]), "then the column")
	_history(panel).undo()
	assert_eq(hole.rows, PackedStringArray(["RRR", "RRR"]), "then the stroke")
	assert_false(_history(panel).has_undo(), "nothing left to undo")


func test_edit_that_changes_nothing_adds_no_step() -> void:
	var hole := _hole("Hole", ["R"], 4)
	var panel := _panel(hole)
	panel.resize_buttons[&"remove_top"].pressed.emit()
	panel.par_buttons[4].pressed.emit()
	_stroke(panel, [Vector2i(0, 0)], TileKind.Type.ROUGH)
	assert_eq(_history(panel).get_history_count(), 0, "no step")


func test_undoing_a_hole_that_is_not_shown() -> void:
	var first := _hole("First", ["RR"])
	var second := _hole("Second", ["FF"])
	var panel := _panel(first)
	panel.resize_buttons[&"add_bottom"].pressed.emit()
	panel.hole = second
	_history(panel).undo()
	assert_eq(first.rows, PackedStringArray(["RR"]), "the first hole as before the edit")
	assert_eq(second.rows, PackedStringArray(["FF"]), "the shown hole unchanged")
	assert_true(panel.hole == second and panel.view.hole == second, "still shown")
	assert_false(panel.is_unsaved(second), "the shown hole not marked")
	assert_true(panel.is_unsaved(first), "the undone hole marked")


func test_undo_and_redo_mark_the_hole_unsaved() -> void:
	var hole := _hole("Saved", ["RR"])
	hole.take_over_path(SAVE_PATH)
	var panel := _panel(hole)
	_stroke(panel, [Vector2i(0, 0)], TileKind.Type.GREEN)
	assert_eq(panel.save(hole), OK)
	_history(panel).undo()
	assert_true(panel.is_unsaved(hole), "unsaved after undo, though back as saved")
	assert_true(panel.view.unsaved, "title marked")
	assert_eq(panel.save(hole), OK)
	_history(panel).redo()
	assert_true(panel.is_unsaved(hole), "unsaved after redo")
	DirAccess.remove_absolute(SAVE_PATH)


func test_unfinished_stroke_counts_as_unsaved() -> void:
	var hole := _hole("Saved", ["RRR"])
	hole.take_over_path(SAVE_PATH)
	var panel := _panel(hole)
	assert_false(panel.is_unsaved(hole), "no unsaved edits")
	_stroke(panel, [Vector2i(0, 0), Vector2i(1, 0)], TileKind.Type.BUNKER, false)
	assert_true(panel.is_unsaved(hole), "unsaved while the button is held")
	assert_true(panel.unsaved_status().contains(SAVE_PATH), "closing would ask")
	assert_eq(_history(panel).get_history_count(), 0, "not a step before the release")
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	panel.view._gui_input(up)
	assert_eq(_history(panel).get_history_count(), 1, "one step on release")


func test_edit_while_a_stroke_is_held_comes_after_the_stroke() -> void:
	var hole := _hole("Hole", ["RR"], 4)
	var panel := _panel(hole)
	_stroke(panel, [Vector2i(0, 0)], TileKind.Type.BUNKER, false)
	# A resize and a par button activated from the keyboard, with the mouse button still held.
	panel.resize_buttons[&"add_right"].pressed.emit()
	panel.par_buttons[5].pressed.emit()
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	panel.view._gui_input(up)
	assert_eq(_history(panel).get_history_count(), 3, "stroke, resize and par, one step each")
	_history(panel).undo()
	assert_eq(hole.par, 4, "par first")
	_history(panel).undo()
	assert_eq(hole.rows, PackedStringArray(["BR"]), "then the resize")
	_history(panel).undo()
	assert_eq(hole.rows, PackedStringArray(["RR"]), "then the stroke: no paint left")


# Showing the hole's problems: the checks list HoleCheck.problems, the course check's own words and order.

## The checks' text for the problems `HoleCheck.problems` finds in `hole` now.
func _expected_checks(hole: HoleData) -> String:
	var problems := HoleCheck.problems(hole)
	return HolePanel.PASSES if problems.is_empty() else "\n".join(problems)


func test_checks_of_a_valid_hole() -> void:
	var panel := _panel(_hole("Valid", ["EF", "GH"]))
	assert_eq(panel.check_label.text, HolePanel.PASSES)
	assert_eq(panel.check_heading.text, "Checks")


func test_checks_with_no_hole() -> void:
	var panel := _panel(null)
	assert_eq(panel.check_label.text, "")
	assert_eq(panel.check_heading.text, "")
	panel.hole = _hole("Valid", ["EF", "GH"])
	panel.hole = null
	assert_eq(panel.check_label.text, "", "emptied again")
	assert_eq(panel.check_heading.text, "", "emptied again")


func test_checks_of_a_broken_hole() -> void:
	var hole := _hole("Broken", ["FHG", "RHG"], 0)
	var panel := _panel(hole)
	var lines := panel.check_label.text.split("\n")
	assert_eq(lines, PackedStringArray(["par 0 is outside 3-5", "no tee (E)", "2 cups (H), expected 1"]))
	assert_false(panel.check_label.text.contains(HolePanel.PASSES), "does not pass")
	assert_eq(panel.check_heading.text, "Checks: 3 problems")


func test_checks_match_the_course_check() -> void:
	var broken: Array[HoleData] = [
		_hole("Par too low", ["EF", "GH"], 2),
		_hole("Par too high", ["EF", "GH"], 6),
		_hole("No rows", [], 4),
		_hole("No rows, no par", [], 0),
		_hole("Rows of different widths", ["EFF", "GH"]),
		_hole("Unknown characters", ["EQ", "G?H"]),
		_hole("No tee", ["FF", "GH"]),
		_hole("No cup", ["EF", "GG"]),
		_hole("Two cups", ["EH", "GH"]),
		_hole("No green next to the cup", ["EF", "FH"]),
		_hole("Everything", ["Q", "HH", "R"], 9),
	]
	var panel := _panel(null)
	for hole in broken:
		panel.hole = hole
		assert_false(HoleCheck.problems(hole).is_empty(), "%s is broken" % hole.hole_name)
		assert_eq(panel.check_label.text, _expected_checks(hole), hole.hole_name)
	var list: CourseList = load("res://courses/course_list.tres")
	for course in list.courses:
		for hole in course.holes:
			panel.hole = hole
			assert_eq(panel.check_label.text, _expected_checks(hole), "%s: %s" % [course.course_name, hole.hole_name])


func test_painting_fixes_a_problem() -> void:
	var hole := _hole("No tee", ["FF", "GH"])
	var panel := _panel(hole)
	assert_eq(panel.check_label.text, "no tee (E)")
	_stroke(panel, [Vector2i(1, 0), Vector2i(0, 0)], TileKind.Type.TEE, false)
	assert_eq(hole.rows, PackedStringArray(["EE", "GH"]), "painted, button still held")
	assert_eq(panel.check_label.text, HolePanel.PASSES, "passes before the release")
	panel.view.end_stroke()


func test_undo_brings_a_problem_back() -> void:
	var hole := _hole("No tee", ["FF", "GH"])
	var panel := _panel(hole)
	_paint(panel, Vector2i(0, 0), TileKind.Type.TEE)
	assert_eq(panel.check_label.text, HolePanel.PASSES)
	_history(panel).undo()
	assert_eq(panel.check_label.text, "no tee (E)", "missing tee shown again")
	_history(panel).redo()
	assert_eq(panel.check_label.text, HolePanel.PASSES, "and gone after redo")


func test_resizing_and_par_change_the_problems() -> void:
	var hole := _hole("Ragged", ["EFF", "GH"])
	var panel := _panel(hole)
	assert_true(panel.check_label.text.contains("row 1 is 2 wide, expected 3"), panel.check_label.text)
	panel.resize_buttons[&"add_left"].pressed.emit()
	assert_eq(hole.rows, PackedStringArray(["REFF", "RGHR"]), "rows evened out")
	assert_false(panel.check_label.text.contains("wide"), "no row width problem: %s" % panel.check_label.text)
	hole.par = 0
	assert_true(panel.check_label.text.contains("par 0 is outside 3-5"), panel.check_label.text)
	panel.par_buttons[4].pressed.emit()
	assert_false(panel.check_label.text.contains("par"), "no par problem: %s" % panel.check_label.text)
	assert_eq(panel.check_label.text, _expected_checks(hole))


func test_hole_changed_elsewhere() -> void:
	var hole := _hole("Valid", ["EF", "GH"])
	var panel := _panel(hole)
	assert_eq(panel.check_label.text, HolePanel.PASSES)
	hole.rows = PackedStringArray(["EF", "GG"])
	assert_eq(panel.check_label.text, "0 cups (H), expected 1", "missing cup shown")


func test_saving_a_broken_hole() -> void:
	var hole := _hole("Broken", ["RRR", "RRR"], 4)
	hole.take_over_path(SAVE_PATH)
	var panel := _panel(hole)
	_paint(panel, Vector2i(1, 1), TileKind.Type.TREES)
	var problems := panel.check_label.text
	assert_true(problems.contains("no tee (E)"), problems)
	assert_eq(panel.save(hole), OK, "saved")
	var saved: HoleData = ResourceLoader.load(SAVE_PATH, "", ResourceLoader.CACHE_MODE_IGNORE)
	DirAccess.remove_absolute(SAVE_PATH)
	assert_true(saved != null and saved.rows == PackedStringArray(["RRR", "RTR"]), "written as any hole")
	assert_false(panel.is_unsaved(hole), "no longer unsaved")
	assert_eq(panel.check_label.text, problems, "problems still shown")


func test_a_long_list_of_problems_scrolls() -> void:
	var panel := _panel(_hole("Valid", ["EF", "GH"]))
	var height := panel.get_combined_minimum_size().y
	var rows: Array[String] = []
	for y in 20:
		rows.append("?".repeat(10))
	panel.hole = _hole("Pasted in badly", rows)
	assert_eq(panel.check_label.text.split("\n").size(), HoleCheck.problems(panel.hole).size(), "every problem listed")
	assert_eq(panel.get_combined_minimum_size().y, height, "the tab grows no taller")
	var scroll := panel.save_button.get_parent().get_parent() as ScrollContainer
	assert_true(scroll != null and scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED,
			"Save sits in a sidebar that scrolls")
