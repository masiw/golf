@tool
extends VBoxContainer
## The course tool's list of courses: each course with its holes in playing order, a name field and the buttons
## that edit them. Only shows and asks: every edit is a signal, and the panel (hole_panel.gd) makes it.
##
## Follows `changed` of the list, its courses and their holes, so edits made elsewhere show too. What is chosen
## in the list (a course, or a hole on one) is what the buttons act on. The hole shown in the tool is marked
## with a background, whatever is chosen.

## A hole was chosen in the list.
signal hole_chosen(hole: HoleData)
signal rename_requested(course: CourseData, course_name: String)
## `step` is -1 for up and 1 for down.
signal move_hole_requested(course: CourseData, hole: HoleData, step: int)
signal move_course_requested(course: CourseData, step: int)
signal remove_hole_requested(course: CourseData, hole: HoleData)
signal new_hole_requested(course: CourseData)
signal add_draft_requested(course: CourseData, hole: HoleData)
signal new_course_requested(course_name: String)
signal save_requested

const CourseEdit := preload("res://addons/course_tool/course_edit.gd")

const _WIDTH := 260.0
const _MARK_COLOR := Color("4a6fa5")
const _PROBLEM_COLOR := Color("ff7a7a")
## The most lines a failure takes up, so it cannot push the buttons out of reach. The tooltip has all of it.
const _MESSAGE_LINES := 6
const _UNSAVED := " *"

## The courses shown, or null for none.
var course_list: CourseList:
	set(value):
		course_list = value
		_choose_shown_hole()
		refresh()

## The hole shown in the tool, on a course or not.
var shown_hole: HoleData:
	set(value):
		if value == shown_hole:
			return
		shown_hole = value
		_choose_shown_hole()
		refresh()
		if _chosen_hole != null and tree.get_selected() != null:
			tree.scroll_to_item(tree.get_selected())

## What has unsaved edits: the panel's own dictionary, read only here.
var unsaved: Dictionary[Resource, bool] = {}
## Returns the holes that can be added to a course, as an Array[HoleData]. Called when the menu opens.
var find_drafts: Callable
## Shown instead of the courses when there is no list.
var no_list_text := "":
	set(value):
		no_list_text = value
		no_list_label.text = value

var heading: Label
var tree: Tree
var no_list_label: Label
## The name of the chosen course. Enter or leaving the field renames it.
var name_edit: LineEdit
var up_button: Button
var down_button: Button
var remove_button: Button
var new_hole_button: Button
var add_draft_button: MenuButton
var new_course_button: Button
var save_button: Button
## Says what could not be written last, or nothing.
var message: Label
## Asks for a new course's name.
var new_course_dialog: ConfirmationDialog
var new_course_name: LineEdit

## What is chosen: a course, with `_chosen_hole` one of its holes or null for the course itself.
var _chosen_course: CourseData
var _chosen_hole: HoleData
## The course and name the name field was last filled from, to tell an edited name from a shown one.
var _named_course: CourseData
var _shown_name := ""
## The rows the tree shows now, and their items.
var _rows: Array[Row] = []
var _items: Array[TreeItem] = []
## The resources whose `changed` the list follows.
var _followed: Array[Resource] = []
## The holes offered in the open drafts menu, by item index.
var _drafts: Array[HoleData] = []
## Whether the list is being changed from code, so the tree's own signals are not the user's.
var _updating := false


## One line of the tree: a course, or a hole on it.
class Row:
	var course: CourseData
	var hole: HoleData
	var is_hole := false
	var text := ""

	func same_as(other: Row) -> bool:
		return course == other.course and hole == other.hole and is_hole == other.is_hole and text == other.text


func _init() -> void:
	custom_minimum_size.x = _WIDTH
	heading = Label.new()
	add_child(heading)

	no_list_label = Label.new()
	no_list_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	no_list_label.custom_minimum_size.x = 1.0
	no_list_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(no_list_label)

	tree = Tree.new()
	tree.hide_root = true
	tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tree.item_selected.connect(_on_item_selected)
	add_child(tree)

	name_edit = LineEdit.new()
	name_edit.placeholder_text = "Course name"
	name_edit.tooltip_text = "The chosen course's name"
	name_edit.text_submitted.connect(func(_text: String) -> void: commit_name())
	name_edit.focus_exited.connect(commit_name)
	add_child(name_edit)

	var buttons := GridContainer.new()
	buttons.columns = 2
	add_child(buttons)
	up_button = _button(buttons, "Up", "Move the chosen hole or course up", _on_move_pressed.bind(-1))
	down_button = _button(buttons, "Down", "Move the chosen hole or course down", _on_move_pressed.bind(1))
	new_hole_button = _button(buttons, "New hole", "Create a blank hole at the end of the chosen course, and save both",
			func() -> void: new_hole_requested.emit(_chosen_course))
	remove_button = _button(buttons, "Remove from course", "Take the chosen hole off its course. Its file stays, as a draft",
			func() -> void: remove_hole_requested.emit(_chosen_course, _chosen_hole))
	add_draft_button = MenuButton.new()
	add_draft_button.text = "Add draft"
	add_draft_button.flat = false
	add_draft_button.tooltip_text = "Add a hole that is on no course to the end of the chosen course"
	add_draft_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_draft_button.about_to_popup.connect(_fill_drafts)
	add_draft_button.get_popup().index_pressed.connect(_on_draft_pressed)
	buttons.add_child(add_draft_button)
	new_course_button = _button(buttons, "New course…", "Create a course with one blank hole, and save it",
			_on_new_course_pressed)
	save_button = Button.new()
	save_button.text = "Save courses"
	save_button.tooltip_text = "Save every edited course and the order of the courses"
	save_button.pressed.connect(func() -> void: save_requested.emit())
	add_child(save_button)

	message = Label.new()
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.custom_minimum_size.x = 1.0
	message.max_lines_visible = _MESSAGE_LINES
	message.mouse_filter = Control.MOUSE_FILTER_STOP
	message.add_theme_color_override(&"font_color", _PROBLEM_COLOR)
	add_child(message)

	new_course_dialog = ConfirmationDialog.new()
	new_course_dialog.title = "New course"
	new_course_dialog.ok_button_text = "Create"
	new_course_name = LineEdit.new()
	new_course_name.placeholder_text = "Course name"
	new_course_name.text_changed.connect(func(_text: String) -> void: _refresh_dialog())
	new_course_dialog.add_child(new_course_name)
	new_course_dialog.register_text_enter(new_course_name)
	new_course_dialog.confirmed.connect(func() -> void: new_course_requested.emit(new_course_name.text))
	add_child(new_course_dialog)
	refresh()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_ENTER_TREE:
			refresh()
		# So courses that outlive the list don't keep calling into it.
		NOTIFICATION_EXIT_TREE:
			_follow([])


## Chooses `course`, or with `hole` that hole on it, for the buttons to act on. Does not show the hole.
func choose(course: CourseData, hole: HoleData = null) -> void:
	_chosen_course = course
	_chosen_hole = hole
	refresh()


func chosen_course() -> CourseData:
	return _chosen_course


## The chosen hole, or null when a course or nothing is chosen.
func chosen_hole() -> HoleData:
	return _chosen_hole


## The text of every line, top to bottom.
func shown_texts() -> PackedStringArray:
	var texts := PackedStringArray()
	for item in _items:
		texts.append(item.get_text(0))
	return texts


## The text of the lines marked as the hole shown in the tool.
func marked_texts() -> PackedStringArray:
	var texts := PackedStringArray()
	for item in _items:
		if item.get_custom_bg_color(0) == _MARK_COLOR:
			texts.append(item.get_text(0))
	return texts


## Asks to rename the course when the name in the field was edited. The panel also calls it before saving, so
## a name still being typed is not left out. An empty name is not taken: the field shows the course's name again.
func commit_name() -> void:
	if _named_course == null or name_edit.text == _shown_name:
		return
	var new_name := name_edit.text
	# Before asking: the rename comes back here as a change of the course.
	_show_name(_named_course)
	rename_requested.emit(_named_course, new_name)


## Says what failed, or nothing for "".
func show_message(text: String) -> void:
	message.text = text
	message.tooltip_text = text


## Brings the list, the name field and the buttons in line with the courses and what is chosen.
func refresh() -> void:
	if message == null or new_course_dialog == null:
		return  # still being built
	_drop_stale_choice()
	var followed: Array[Resource] = []
	if is_inside_tree() and course_list != null:
		followed.append(course_list)
		for course in course_list.courses:
			# A broken list can have a course twice, or a hole; each is followed once.
			if course != null and not followed.has(course):
				followed.append(course)
				for hole in course.holes:
					if hole != null and not followed.has(hole):
						followed.append(hole)
	_follow(followed)

	heading.text = "Courses" + (_UNSAVED if unsaved.has(course_list) else "")
	tree.visible = course_list != null
	no_list_label.visible = course_list == null
	_refresh_tree()
	if _chosen_course != _named_course or (_chosen_course != null and _chosen_course.course_name != _shown_name):
		_show_name(_chosen_course)
	_refresh_buttons()


func _refresh_tree() -> void:
	_updating = true
	var rows := _make_rows()
	# Only when something changed: painting a hole comes here on every cell, and a tree cannot be
	# rebuilt while it reports a selection.
	if not _same_rows(rows):
		_rebuild(rows)
	for i in _items.size():
		var row := _rows[i]
		var item := _items[i]
		if row.hole != null and row.hole == shown_hole:
			item.set_custom_bg_color(0, _MARK_COLOR)
		else:
			item.clear_custom_bg_color(0)
	var chosen := _chosen_item()
	if chosen == null:
		tree.deselect_all()
	elif chosen != tree.get_selected():
		if _chosen_hole != null:
			chosen.get_parent().collapsed = false
		chosen.select(0)
	_updating = false


func _make_rows() -> Array[Row]:
	var rows: Array[Row] = []
	if course_list == null:
		return rows
	for course in course_list.courses:
		var course_row := Row.new()
		course_row.course = course
		course_row.text = "(missing course)"
		rows.append(course_row)
		if course == null:
			continue
		course_row.text = course.course_name + (_UNSAVED if unsaved.has(course) else "")
		for i in course.holes.size():
			var row := Row.new()
			row.course = course
			row.hole = course.holes[i]
			row.is_hole = true
			row.text = "%d  (missing hole)" % (i + 1)
			if row.hole != null:
				row.text = "%d  %s%s" % [i + 1, row.hole.hole_name, _UNSAVED if unsaved.has(row.hole) else ""]
			rows.append(row)
	return rows


func _same_rows(rows: Array[Row]) -> bool:
	if rows.size() != _rows.size():
		return false
	for i in rows.size():
		if not rows[i].same_as(_rows[i]):
			return false
	return true


## Fills the tree with `rows`. Courses folded up stay so.
func _rebuild(rows: Array[Row]) -> void:
	var folded: Array[CourseData] = []
	for i in _items.size():
		if not _rows[i].is_hole and _items[i].collapsed:
			folded.append(_rows[i].course)
	tree.clear()
	_items.clear()
	_rows = rows
	var root := tree.create_item()
	var course_item: TreeItem
	for row in rows:
		var item := tree.create_item(course_item if row.is_hole else root)
		item.set_text(0, row.text)
		item.set_selectable(0, row.course != null and (row.hole != null or not row.is_hole))
		_items.append(item)
		if not row.is_hole:
			course_item = item
	for i in rows.size():
		if not rows[i].is_hole:
			_items[i].collapsed = folded.has(rows[i].course)


func _chosen_item() -> TreeItem:
	if _chosen_course == null:
		return null
	for i in _rows.size():
		if _rows[i].course == _chosen_course and _rows[i].hole == _chosen_hole \
				and _rows[i].is_hole == (_chosen_hole != null):
			return _items[i]
	return null


## Chooses the shown hole when it is on a course. A draft leaves its course chosen, if any, so the draft can be
## added to it.
func _choose_shown_hole() -> void:
	_chosen_hole = null
	if course_list == null or shown_hole == null:
		return
	for course in course_list.courses:
		if course != null and course.holes.has(shown_hole):
			_chosen_course = course
			_chosen_hole = shown_hole
			return


## Lets go of a chosen course that left the list, and of a chosen hole that left its course.
func _drop_stale_choice() -> void:
	if course_list == null or not course_list.courses.has(_chosen_course):
		_chosen_course = null
	if _chosen_course == null or not _chosen_course.holes.has(_chosen_hole):
		_chosen_hole = null


func _show_name(course: CourseData) -> void:
	_named_course = course
	_shown_name = course.course_name if course != null else ""
	name_edit.text = _shown_name


## Buttons that would do nothing are disabled.
func _refresh_buttons() -> void:
	name_edit.editable = _chosen_course != null
	up_button.disabled = not _can_move(-1)
	down_button.disabled = not _can_move(1)
	remove_button.disabled = not CourseEdit.can_remove(_chosen_course, _chosen_hole)
	new_hole_button.disabled = not CourseEdit.has_own_file(_chosen_course)
	add_draft_button.disabled = _chosen_course == null
	new_course_button.disabled = not CourseEdit.has_own_file(course_list)
	save_button.disabled = course_list == null


func _can_move(step: int) -> bool:
	if _chosen_hole != null:
		return CourseEdit.can_move(_chosen_course.holes, _chosen_hole, step)
	return _chosen_course != null and CourseEdit.can_move(course_list.courses, _chosen_course, step)


func _refresh_dialog() -> void:
	new_course_dialog.get_ok_button().disabled = new_course_name.text.strip_edges().is_empty()


func _on_item_selected() -> void:
	if _updating:
		return
	var index := _items.find(tree.get_selected())
	if index < 0:
		return
	choose(_rows[index].course, _rows[index].hole)
	if _chosen_hole != null:
		hole_chosen.emit(_chosen_hole)


func _on_move_pressed(step: int) -> void:
	if not _can_move(step):
		return
	if _chosen_hole != null:
		move_hole_requested.emit(_chosen_course, _chosen_hole, step)
	else:
		move_course_requested.emit(_chosen_course, step)


func _fill_drafts() -> void:
	_drafts.assign(find_drafts.call() if find_drafts.is_valid() else [])
	var popup := add_draft_button.get_popup()
	popup.clear()
	for hole in _drafts:
		popup.add_item("%s (%s)" % [hole.hole_name, hole.resource_path.get_file()])
	if _drafts.is_empty():
		popup.add_item("No drafts")
		popup.set_item_disabled(0, true)


func _on_draft_pressed(index: int) -> void:
	if index < _drafts.size():
		add_draft_requested.emit(_chosen_course, _drafts[index])


func _on_new_course_pressed() -> void:
	new_course_name.text = ""
	_refresh_dialog()
	new_course_dialog.popup_centered(Vector2i(360, 0))
	new_course_name.grab_focus()


## Follows `changed` of exactly these resources.
func _follow(resources: Array[Resource]) -> void:
	for resource in _followed:
		if not resources.has(resource):
			resource.changed.disconnect(refresh)
	for resource in resources:
		if not _followed.has(resource):
			resource.changed.connect(refresh)
	_followed = resources


static func _button(parent: Control, text: String, tooltip: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.tooltip_text = tooltip
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(on_pressed)
	parent.add_child(button)
	return button
