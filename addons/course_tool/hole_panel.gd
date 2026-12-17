@tool
extends HBoxContainer
## The course tool's Course tab: the list of courses (course_tree.gd), then a sidebar for the shown hole
## (palette, par, checks, Save), then a board with the hole view and the resize buttons, which sit against the
## grid's edges. The one owner of undo, unsaved marks and saving, for holes, courses and the course list alike.
##
## The checks list what `HoleCheck.problems` finds in the hole, in its order and words, so the tool and the
## course tests cannot disagree. They follow the hole through `_refresh()`, like the other controls.
##
## Built in code, with no file access until the courses are loaded (load_course_list(), by the plugin) or
## something is saved, so it can be created in headless editor runs.
## Tracks which holes and courses have unsaved edits made here, by resource, so the mark stays with its hole when
## another one is shown. Edits made elsewhere (inspector, text editor) are the editor's to track.
## Every edit is one step in `undo_redo`; undoing or redoing it marks its hole or course unsaved again.
## Creating a hole or a course is no step: it writes its files at once.

## A hole was chosen in the list of courses, or created there, and is now shown.
signal hole_chosen(hole: HoleData)
## Files that creating a hole or a course wrote, or removed again because it failed.
signal files_changed(paths: PackedStringArray)

const CourseEdit := preload("res://addons/course_tool/course_edit.gd")
const CourseTree := preload("res://addons/course_tool/course_tree.gd")
const HoleView := preload("res://addons/course_tool/hole_view.gd")
const HoleEdit := preload("res://addons/course_tool/hole_edit.gd")

## The par values that can be chosen.
const PARS: Array[int] = [3, 4, 5]
const _SWATCH_PX := 16
## Columns of the palette.
const _PALETTE_COLUMNS := 2
## Space between the grid and the resize buttons around it.
const _GAP := 4.0
## What the checks say about a hole with no problems.
const PASSES := "Passes the checks"
## The colour of problems and save failures.
const _PROBLEM_COLOR := Color("ff7a7a")

## The hole shown and edited, or null for none.
var hole: HoleData:
	set(value):
		if value == hole:
			return
		_listen(false)
		hole = value
		_listen(is_inside_tree())
		view.hole = value
		course_tree.shown_hole = value
		_refresh()

## The game's courses, or null while there is no course list.
var course_list: CourseList:
	set(value):
		course_list = value
		course_tree.course_list = value
		_refresh()

## Where new files go and the course list is. Tests use a folder of their own.
var holes_dir := "res://holes/"
var courses_dir := "res://courses/"
var course_list_path := "res://courses/course_list.tres"

## How files are written, copied, renamed and removed, and failures logged. Tests replace them to make a write fail without the
## engine logging an error.
var write_file := func(resource: Resource, path: String) -> Error:
	return ResourceSaver.save(resource, path)
var copy_file := func(from: String, to: String) -> Error:
	return DirAccess.copy_absolute(from, to)
var rename_file := func(from: String, to: String) -> Error:
	return DirAccess.rename_absolute(from, to)
var remove_file := func(path: String) -> Error:
	return DirAccess.remove_absolute(path)
var report_failure := func(failure: String) -> void:
	push_error("Course tool: " + failure)

## The list of courses, with its buttons.
var course_tree: CourseTree
var view: HoleView
## One toggle button per tile type, in a ButtonGroup; the pressed one is the view's paint_type.
var palette_buttons: Dictionary[TileKind.Type, Button] = {}
## Add and remove buttons per side: &"add_top", &"remove_top", &"add_bottom", ... &"remove_right".
var resize_buttons: Dictionary[StringName, Button] = {}
## The pair of resize buttons on each side of the grid: &"top", &"bottom", &"left", &"right".
var resize_bars: Dictionary[StringName, BoxContainer] = {}
var par_buttons: Dictionary[int, Button] = {}
## Shows the hole's par as it is, also outside PARS.
var par_label: Label
## Names the checks and counts the hole's problems; empty with no hole.
var check_heading: Label
## The hole's problems, one per line, or PASSES; empty with no hole.
var check_label: Label
var save_button: Button
## Says why the last save failed, or nothing.
var save_message: Label

## The undo history edits are recorded in: the editor's EditorUndoRedoManager (set by the plugin) or a
## core UndoRedo. The two differ in create_action() and add_do_method(), see _start_action() and _add_marks().
## Defaults to a core UndoRedo of the panel's own, which tests undo and redo through.
var undo_redo: Object

## The holes, courses and course list with unsaved edits made in the tool. The list of courses reads it too.
var _unsaved: Dictionary[Resource, bool] = {}
## The copies that could not be put back after a failed write, by the path of their file: its last good version,
## while the file itself may be damaged.
var _kept_backups: Dictionary[String, String] = {}
## The edit each resize button makes, by its key in resize_buttons.
var _resizes: Dictionary[StringName, Callable] = {}
## The panel's own history, freed with the panel. An Object, not reference counted.
var _own_undo_redo := UndoRedo.new()


func _init() -> void:
	undo_redo = _own_undo_redo
	course_tree = CourseTree.new()
	course_tree.unsaved = _unsaved
	course_tree.find_drafts = drafts
	course_tree.hole_chosen.connect(_show_chosen)
	course_tree.rename_requested.connect(rename_course)
	course_tree.move_hole_requested.connect(move_hole)
	course_tree.move_course_requested.connect(move_course)
	course_tree.remove_hole_requested.connect(remove_hole)
	course_tree.add_draft_requested.connect(add_draft)
	course_tree.new_hole_requested.connect(create_hole)
	course_tree.new_course_requested.connect(create_course)
	course_tree.save_requested.connect(save_courses)
	add_child(course_tree)

	# The sidebar scrolls, so a long list of problems never pushes Save out of reach or grows the tab.
	var sidebar_scroll := ScrollContainer.new()
	sidebar_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sidebar_scroll)
	var sidebar := VBoxContainer.new()
	sidebar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sidebar_scroll.add_child(sidebar)

	sidebar.add_child(_heading("Paint"))
	var palette_grid := GridContainer.new()
	palette_grid.columns = _PALETTE_COLUMNS
	sidebar.add_child(palette_grid)
	var palette := ButtonGroup.new()
	for type: TileKind.Type in TileKind.NAMES:
		var button := Button.new()
		button.toggle_mode = true
		button.button_group = palette
		button.text = TileKind.NAMES[type]
		button.icon = _swatch(TileKind.COLORS[type])
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.tooltip_text = "Paint %s (%s)" % [TileKind.NAMES[type], TileKind.CHAR_TO_TYPE.find_key(type)]
		button.pressed.connect(_on_palette_pressed.bind(type))
		palette_grid.add_child(button)
		palette_buttons[type] = button
	sidebar.add_child(HSeparator.new())

	par_label = _heading("Par")
	sidebar.add_child(par_label)
	var par_row := HBoxContainer.new()
	sidebar.add_child(par_row)
	var pars := ButtonGroup.new()
	pars.allow_unpress = false
	for par in PARS:
		var button := Button.new()
		button.toggle_mode = true
		button.button_group = pars
		button.text = str(par)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.tooltip_text = "Set par to %d" % par
		button.pressed.connect(_on_par_pressed.bind(par))
		par_row.add_child(button)
		par_buttons[par] = button
	sidebar.add_child(HSeparator.new())

	check_heading = _heading("")
	sidebar.add_child(check_heading)
	check_label = Label.new()
	check_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	check_label.custom_minimum_size.x = 1.0
	sidebar.add_child(check_label)
	sidebar.add_child(HSeparator.new())

	save_button = Button.new()
	save_button.text = "Save"
	save_button.tooltip_text = "Save the hole to its file"
	save_button.pressed.connect(func() -> void: save(hole))
	sidebar.add_child(save_button)
	save_message = Label.new()
	save_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	save_message.custom_minimum_size.x = 1.0
	save_message.add_theme_color_override(&"font_color", _PROBLEM_COLOR)
	sidebar.add_child(save_message)

	# A plain Control, so the resize bars can be placed by hand around the grid the view draws.
	var board := Control.new()
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board.clip_contents = true
	add_child(board)
	view = HoleView.new()
	# Painting marks the hole unsaved on every change, so a stroke still in progress counts; the finished
	# stroke is recorded as one step.
	view.edited.connect(func() -> void: _mark_unsaved(hole))
	view.stroke_finished.connect(_on_stroke_finished)
	view.resized.connect(_place_resize_bars)
	board.add_child(view)
	for side: StringName in [&"top", &"bottom", &"left", &"right"]:
		var bar: BoxContainer = HBoxContainer.new() if side in [&"top", &"bottom"] else VBoxContainer.new()
		var is_row := side in [&"top", &"bottom"]
		for add: bool in [true, false]:
			var key := StringName(("add_" if add else "remove_") + side)
			var button := Button.new()
			button.text = "+" if add else "−"
			button.tooltip_text = "%s a %s at the %s" % ["Add" if add else "Remove",
					"row" if is_row else "column", side]
			button.pressed.connect(_on_resize_pressed.bind(key))
			bar.add_child(button)
			resize_buttons[key] = button
			_resizes[key] = _resize_edit(side, add)
		board.add_child(bar)
		resize_bars[side] = bar
	palette_buttons[view.paint_type].set_pressed_no_signal(true)
	_refresh()


func _ready() -> void:
	# The editor's main screen is a container, which sizes the panel by these flags. The anchors fill
	# the parent should it ever be a plain Control.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_ENTER_TREE:
			_listen(true)
		NOTIFICATION_THEME_CHANGED:
			if view != null:
				_place_resize_bars()
		NOTIFICATION_EXIT_TREE:
			_listen(false)
		NOTIFICATION_PREDELETE:
			if undo_redo == _own_undo_redo:
				undo_redo = null
			_own_undo_redo.free()


## Loads the course list from its file. Without one, or with a file that is no course list, the tab says so.
func load_course_list() -> void:
	course_list = load(course_list_path) as CourseList if ResourceLoader.exists(course_list_path) else null


## Whether `resource` (a hole, a course or the course list) has edits made in the tool that are not saved.
func is_unsaved(resource: Resource) -> bool:
	return _unsaved.has(resource)


## Whether `resource` is a file of its own, which the tool can save it to.
func can_save(resource: Resource) -> bool:
	return CourseEdit.has_own_file(resource)


## Writes `a_hole` to its file and clears its unsaved mark. When writing fails, the hole stays unsaved and
## the failure, with the file and the reason, is shown under the Save button and logged as an error, so it
## also reaches the editor's Output panel when the editor saves.
func save(a_hole: HoleData) -> Error:
	if not can_save(a_hole):
		return ERR_FILE_BAD_PATH
	var failures := _write(a_hole)
	save_message.text = "\n".join(failures)
	_refresh()
	return OK if failures.is_empty() else ERR_FILE_CANT_WRITE


## Saves every course with unsaved edits, and the course list when its order was edited. Returns a failure
## message for each that could not be written, also shown under the list's buttons.
func save_courses() -> PackedStringArray:
	course_tree.commit_name()
	var failures := _write_unsaved(false)
	course_tree.show_message("\n".join(failures))
	_refresh()
	return failures


## Saves every unsaved hole, course and course list that has a file of its own. Returns a failure message for
## each that could not be written (see save()), so none when everything was saved; the messages under the Save
## buttons list them all.
func save_all() -> PackedStringArray:
	var failures := _write_unsaved(true)
	save_message.text = "\n".join(failures)
	failures.append_array(save_courses())
	return failures


## What a failed save says: the file and the reason.
static func save_failure(path: String, error: Error) -> String:
	return "Could not save %s: %s" % [path, error_string(error)]


## What the editor asks before closing with unsaved edits, or "" with none. Lists every unsaved hole and course,
## and the course list: those with a file of their own by path (saving writes them), the others by path or name,
## as ones the tool cannot save, so their edits are not lost without a warning.
func unsaved_status() -> String:
	course_tree.commit_name()
	var saveable := PackedStringArray()
	var others := PackedStringArray()
	for resource: Resource in _unsaved:
		if can_save(resource):
			saveable.append(resource.resource_path)
		else:
			others.append(resource.resource_path if not resource.resource_path.is_empty() else _name_of(resource))
	if saveable.is_empty() and others.is_empty():
		return ""
	var lines := PackedStringArray()
	if not saveable.is_empty():
		lines.append("Save changes to these holes and courses before closing?")
		lines.append_array(saveable)
	if not others.is_empty():
		lines.append("These have unsaved changes that the course tool cannot save, as they are not files of their own:")
		lines.append_array(others)
	return "\n".join(lines)


static func _name_of(resource: Resource) -> String:
	if resource is HoleData:
		return (resource as HoleData).hole_name
	return (resource as CourseData).course_name if resource is CourseData else "the course list"


## Writes the unsaved holes, or the unsaved courses and course list. Returns a message for each failure.
func _write_unsaved(holes: bool) -> PackedStringArray:
	var failures := PackedStringArray()
	for resource: Resource in _unsaved.keys():
		if resource is HoleData == holes and can_save(resource):
			failures.append_array(_write(resource))
	return failures


## Writes `resource` to its file: clears its unsaved mark, or logs the failures. The callers show the messages
## it returns, none when it was written.
func _write(resource: Resource) -> PackedStringArray:
	var failures := _replace_file(resource)
	if failures.is_empty():
		_unsaved.erase(resource)
	for failure in failures:
		report_failure.call(failure)
	return failures


## Writes `resource` over its file. A write that fails can leave part of a file (e.g. on a full disk), so the old
## file is copied aside first and put back then. A copy that could not be put back is kept for the next try, as
## the file may be damaged by then. Returns what failed, nothing when it was written.
func _replace_file(resource: Resource) -> PackedStringArray:
	var path := resource.resource_path
	var backup: String = _kept_backups.get(path, "")
	var has_backup := not backup.is_empty() and FileAccess.file_exists(backup)
	if not has_backup and FileAccess.file_exists(path):
		has_backup = true
		backup = _free_backup_path(path)
		var copy_error: Error = copy_file.call(path, backup)
		if copy_error != OK:
			# The file itself is untouched. Only part of a copy may be left.
			if FileAccess.file_exists(backup):
				remove_file.call(backup)
			return PackedStringArray([save_failure(path, copy_error)])
	var failures := PackedStringArray()
	var error: Error = write_file.call(resource, path)
	if error != OK:
		failures.append(save_failure(path, error))
	if has_backup and error == OK:
		# Harmless if it fails: the file is written, and the next save makes a copy of its own.
		remove_file.call(backup)
		_kept_backups.erase(path)
	elif has_backup:
		var restore_error: Error = rename_file.call(backup, path)
		if restore_error == OK:
			_kept_backups.erase(path)
		else:
			_kept_backups[path] = backup
			failures.append("Could not restore %s, its last version is in %s: %s" % [path, backup, error_string(restore_error)])
	return failures


## Where to copy the file at `path`: no existing copy is replaced, as it may be the only good version of the file.
static func _free_backup_path(path: String) -> String:
	var backup := path + ".bak"
	var number := 1
	while FileAccess.file_exists(backup):
		number += 1
		backup = "%s.bak%d" % [path, number]
	return backup


# Course edits. Each is one undo step that finds its hole or course by identity, not by a stored array: creating
# is no step, and undoing an earlier edit must not drop what was created since.

## The holes that can be added to a course: those in the holes folder that are on no course.
func drafts() -> Array[HoleData]:
	var holes: Array[HoleData] = []
	if course_list == null:
		return holes
	for file in DirAccess.get_files_at(holes_dir):
		if file.get_extension() == "tres":
			var found := load(holes_dir.path_join(file)) as HoleData
			if found != null:
				holes.append(found)
	return CourseEdit.drafts(course_list, holes)


## Renames `course`. A name that is empty or only spaces is not taken.
func rename_course(course: CourseData, course_name: String) -> void:
	var new_name := course_name.strip_edges()
	if new_name.is_empty() or new_name == course.course_name:
		return
	view.end_stroke()
	_record("Rename course", course, &"course_name", course.course_name, new_name, true)


## Moves `a_hole` up (`step` -1) or down (1) on `course`, unless it is at that end.
func move_hole(course: CourseData, a_hole: HoleData, step: int) -> void:
	if not CourseEdit.can_move(course.holes, a_hole, step):
		return
	var index := course.holes.find(a_hole)
	_record_calls("Move hole", _place_hole.bind(course, a_hole, index + step), _place_hole.bind(course, a_hole, index))


## Moves `course` up (`step` -1) or down (1) in the course list, unless it is at that end.
func move_course(course: CourseData, step: int) -> void:
	if not CourseEdit.can_move(course_list.courses, course, step):
		return
	var index := course_list.courses.find(course)
	_record_calls("Move course", _place_course.bind(course_list, course, index + step),
			_place_course.bind(course_list, course, index))


## Takes `a_hole` off `course`, unless it is the only one. Its file stays: the hole is a draft.
func remove_hole(course: CourseData, a_hole: HoleData) -> void:
	if not CourseEdit.can_remove(course, a_hole):
		return
	_record_calls("Remove hole from course", _take_hole.bind(course, a_hole),
			_insert_hole.bind(course, a_hole, course.holes.find(a_hole)))


## Adds `a_hole` to the end of `course`, unless it is on a course already.
func add_draft(course: CourseData, a_hole: HoleData) -> void:
	if CourseEdit.is_on_a_course(course_list, a_hole):
		return
	_record_calls("Add hole to course", _insert_hole.bind(course, a_hole, course.holes.size()),
			_take_hole.bind(course, a_hole))


func _place_hole(course: CourseData, a_hole: HoleData, index: int) -> void:
	course.holes = CourseEdit.moved(course.holes, a_hole, index)
	_mark_unsaved(course)


func _insert_hole(course: CourseData, a_hole: HoleData, index: int) -> void:
	course.holes = CourseEdit.inserted(course.holes, a_hole, index)
	_mark_unsaved(course)


func _take_hole(course: CourseData, a_hole: HoleData) -> void:
	course.holes = CourseEdit.without(course.holes, a_hole)
	_mark_unsaved(course)


func _place_course(list: CourseList, course: CourseData, index: int) -> void:
	list.courses = CourseEdit.moved(list.courses, course, index)
	_mark_unsaved(list)


## Creates a blank hole at the end of `course` and shows it. Writes the hole's new file and the course, with any
## unsaved edits it had. Returns whether that worked; if not, everything is as before.
func create_hole(course: CourseData) -> bool:
	_finish_edits()
	if not can_save(course):
		return false
	var new_hole := CourseEdit.blank_hole()
	var created := _create({new_hole: CourseEdit.next_file(holes_dir, "hole_")}, course, &"holes")
	if created:
		_show_chosen(new_hole)
	return created


## Creates a course with one blank hole at the end of the course list and shows the hole. Writes both new files
## and the list, with any unsaved edits it had. Returns whether that worked; if not, everything is as before.
## A name that is empty or only spaces creates nothing.
func create_course(course_name: String) -> bool:
	_finish_edits()
	if course_name.strip_edges().is_empty() or not can_save(course_list):
		return false
	var new_hole := CourseEdit.blank_hole()
	var course := CourseData.new()
	course.course_name = course_name.strip_edges()
	course.holes = [new_hole]
	var created := _create({
		new_hole: CourseEdit.next_file(holes_dir, "hole_"),
		course: CourseEdit.next_file(courses_dir, "course_"),
	}, course_list, &"courses")
	if created:
		_show_chosen(new_hole)
	return created


## Writes new resources to their files, in order, then adds the last one to the end of `parent`'s array
## `property` and writes `parent`. A failed write is rolled back: the new files are removed, and `parent` keeps
## the file, the array and the unsaved mark it had. If its file cannot be put back, it counts as unsaved.
func _create(new_files: Dictionary[Resource, String], parent: Resource, property: StringName) -> bool:
	var before: Array = parent.get(property)
	var failures := PackedStringArray()
	var tried := PackedStringArray()
	for resource: Resource in new_files:
		tried.append(new_files[resource])
		var error: Error = write_file.call(resource, new_files[resource])
		if error != OK:
			failures.append(save_failure(new_files[resource], error))
			break
		# Saving does not give it its path. Without one, the next file would contain it instead of refer to it.
		resource.take_over_path(new_files[resource])
	if failures.is_empty():
		parent.set(property, CourseEdit.inserted(before, new_files.keys().back(), before.size()))
		failures.append_array(_replace_file(parent))
		if not failures.is_empty():
			parent.set(property, before)
	var created := failures.is_empty()
	if created:
		_unsaved.erase(parent)
	else:
		if _kept_backups.has(parent.resource_path):
			_unsaved[parent] = true  # its file may be damaged: saving writes it again, and closing asks
		for path in tried:
			# The write that failed may have left part of its file.
			if FileAccess.file_exists(path):
				var remove_error: Error = remove_file.call(path)
				if remove_error != OK:
					failures.append("Could not remove %s, delete it by hand: %s" % [path, error_string(remove_error)])
	for failure in failures:
		report_failure.call(failure)
	course_tree.show_message("\n".join(failures))
	_refresh()
	files_changed.emit(tried)
	return created


## Ends a stroke still held and takes a course name still being typed, so they come before what follows.
func _finish_edits() -> void:
	view.end_stroke()
	course_tree.commit_name()


## Shows a hole from the list of courses. The plugin also selects it in the editor.
func _show_chosen(a_hole: HoleData) -> void:
	hole = a_hole
	hole_chosen.emit(a_hole)


func _resize_edit(side: String, add: bool) -> Callable:
	match side:
		"top", "bottom":
			var at_top := side == "top"
			return func(rows: PackedStringArray) -> PackedStringArray:
				return HoleEdit.add_row(rows, at_top) if add else HoleEdit.remove_row(rows, at_top)
		_:
			var at_left := side == "left"
			return func(rows: PackedStringArray) -> PackedStringArray:
				return HoleEdit.add_column(rows, at_left) if add else HoleEdit.remove_column(rows, at_left)


func _on_palette_pressed(type: TileKind.Type) -> void:
	view.paint_type = type


func _on_resize_pressed(key: StringName) -> void:
	if hole == null:
		return
	# A button can be activated from the keyboard while a stroke is held: the stroke comes first.
	view.end_stroke()
	var rows: PackedStringArray = _resizes[key].call(hole.rows)
	if rows != hole.rows:
		_record(resize_buttons[key].tooltip_text, hole, &"rows", hole.rows, rows, true)


func _on_par_pressed(par: int) -> void:
	if hole == null:
		return
	view.end_stroke()
	if hole.par != par:
		_record("Set par to %d" % par, hole, &"par", hole.par, par, true)
	_refresh()


## A finished stroke, already painted: recorded as one step.
func _on_stroke_finished(stroke_hole: HoleData, before: PackedStringArray, after: PackedStringArray) -> void:
	_record("Paint tiles", stroke_hole, &"rows", before, after, false)


## Records the edit of `resource`'s `property` from `before` to `after` as one undo step, which also marks the
## resource unsaved when it is done, undone or redone. With `apply`, committing sets the property and marks the
## resource; without, the edit is already made and marked.
func _record(action_name: String, resource: Resource, property: StringName, before: Variant, after: Variant,
		apply: bool) -> void:
	# A stroke can end while the panel is being freed, after its own history is gone.
	if undo_redo == null:
		return
	_start_action(action_name)
	undo_redo.call(&"add_do_property", resource, property, after)
	undo_redo.call(&"add_undo_property", resource, property, before)
	# The step's own resource, not the hole shown then.
	_add_calls(_mark_unsaved.bind(resource), _mark_unsaved.bind(resource))
	undo_redo.call(&"commit_action", apply)


## Makes a course edit as one undo step of two calls on the panel, which also mark what they change unsaved.
func _record_calls(action_name: String, do_call: Callable, undo_call: Callable) -> void:
	_finish_edits()
	_start_action(action_name)
	_add_calls(do_call, undo_call)
	undo_redo.call(&"commit_action")


## Starts an action. In the editor's history: the global one, whatever scene is open or wherever the hole
## lives (the panel, outside any scene, as context, and the history fixed), and without marking it unsaved,
## as the tool tracks unsaved holes itself.
func _start_action(action_name: String) -> void:
	if undo_redo is UndoRedo:
		(undo_redo as UndoRedo).create_action(action_name)
	else:
		undo_redo.call(&"create_action", action_name, UndoRedo.MERGE_DISABLE, self, false, false)
		undo_redo.call(&"force_fixed_history")


## Adds a do and an undo call to the action: methods of the panel with their arguments bound in one bind().
func _add_calls(do_call: Callable, undo_call: Callable) -> void:
	if undo_redo is UndoRedo:
		var history := undo_redo as UndoRedo
		history.add_do_method(do_call)
		history.add_undo_method(undo_call)
	else:
		undo_redo.callv(&"add_do_method", [self, do_call.get_method()] + do_call.get_bound_arguments())
		undo_redo.callv(&"add_undo_method", [self, undo_call.get_method()] + undo_call.get_bound_arguments())


func _mark_unsaved(resource: Resource) -> void:
	if resource != null:
		_unsaved[resource] = true
	_refresh()


## Brings the controls in line with the hole: resize buttons that would change nothing (a size limit)
## are disabled, the par shown is the hole's, the checks list its problems.
func _refresh() -> void:
	if view == null:
		return
	course_tree.no_list_text = "No course list at " + course_list_path
	course_tree.refresh()
	view.unsaved = is_unsaved(hole)
	for key in resize_buttons:
		resize_buttons[key].disabled = hole == null or _resizes[key].call(hole.rows) == hole.rows
	par_label.text = "Par %d" % hole.par if hole != null else "Par"
	for par in par_buttons:
		par_buttons[par].disabled = hole == null
		par_buttons[par].set_pressed_no_signal(hole != null and hole.par == par)
	for type in palette_buttons:
		palette_buttons[type].disabled = hole == null
	save_button.disabled = not can_save(hole)
	_refresh_checks()
	_place_resize_bars()


## Fills the checks from `HoleCheck.problems`. Texts are set only when they change, so a stroke that leaves
## the problems as they were does not lay out the sidebar again.
func _refresh_checks() -> void:
	var heading := ""
	var text := ""
	var problems: Array[String] = []
	if hole != null:
		problems = HoleCheck.problems(hole)
		if problems.is_empty():
			heading = "Checks"
			text = PASSES
		else:
			heading = "Checks: %d problem%s" % [problems.size(), "" if problems.size() == 1 else "s"]
			text = "\n".join(problems)
	if check_heading.text != heading:
		check_heading.text = heading
	if check_label.text != text:
		check_label.text = text
		if problems.is_empty():
			check_label.remove_theme_color_override(&"font_color")
		else:
			check_label.add_theme_color_override(&"font_color", _PROBLEM_COLOR)


## Puts each pair of resize buttons against the middle of its side of the grid.
func _place_resize_bars() -> void:
	# Measured here rather than when built: button sizes depend on the theme, known once in the tree.
	var thickness := 0.0
	for side in resize_bars:
		var bar_size := resize_bars[side].get_combined_minimum_size()
		thickness = maxf(thickness, bar_size.y if side in [&"top", &"bottom"] else bar_size.x)
	view.grid_margin = thickness + _GAP
	var grid := view.grid_rect()
	for side in resize_bars:
		var bar := resize_bars[side]
		var bar_size := bar.get_combined_minimum_size()
		bar.size = bar_size
		var centre := grid.get_center()
		match side:
			&"top":
				bar.position = Vector2(centre.x - bar_size.x / 2.0, grid.position.y - _GAP - bar_size.y)
			&"bottom":
				bar.position = Vector2(centre.x - bar_size.x / 2.0, grid.end.y + _GAP)
			&"left":
				bar.position = Vector2(grid.position.x - _GAP - bar_size.x, centre.y - bar_size.y / 2.0)
			&"right":
				bar.position = Vector2(grid.end.x + _GAP, centre.y - bar_size.y / 2.0)
		bar.position = bar.position.round()


func _listen(on: bool) -> void:
	if hole == null:
		return
	var connected := hole.changed.is_connected(_refresh)
	if on and not connected:
		hole.changed.connect(_refresh)
	elif not on and connected:
		hole.changed.disconnect(_refresh)


static func _heading(text: String) -> Label:
	var label := Label.new()
	label.text = text
	return label


static func _swatch(color: Color) -> Texture2D:
	var image := Image.create_empty(_SWATCH_PX, _SWATCH_PX, false, Image.FORMAT_RGB8)
	image.fill(color)
	return ImageTexture.create_from_image(image)
