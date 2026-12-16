@tool
extends HBoxContainer
## The course tool's Course tab: a sidebar (palette, par, checks, Save) left of a board with the hole view and
## the resize buttons, which sit against the grid's edges.
##
## The checks list what `HoleCheck.problems` finds in the hole, in its order and words, so the tool and the
## course tests cannot disagree. They follow the hole through `_refresh()`, like the other controls.
##
## Built in code, with no file access until a hole is saved, so it can be created in headless editor runs.
## Tracks which holes have unsaved edits made here, by resource, so the mark stays with its hole when
## another one is shown. Edits made elsewhere (inspector, text editor) are the editor's to track.
## Every edit is one step in `undo_redo`; undoing or redoing it marks its hole unsaved again.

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
		_refresh()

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

## The holes with unsaved edits made in the tool.
var _unsaved: Dictionary[HoleData, bool] = {}
## The edit each resize button makes, by its key in resize_buttons.
var _resizes: Dictionary[StringName, Callable] = {}
## The panel's own history, freed with the panel. An Object, not reference counted.
var _own_undo_redo := UndoRedo.new()


func _init() -> void:
	undo_redo = _own_undo_redo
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


## Whether `a_hole` has edits made in the tool that are not saved.
func is_unsaved(a_hole: HoleData) -> bool:
	return _unsaved.has(a_hole)


## Whether `a_hole` is a file of its own, which the tool can save it to.
func can_save(a_hole: HoleData) -> bool:
	return a_hole != null and not a_hole.resource_path.is_empty() and not a_hole.resource_path.contains("::")


## Writes `a_hole` to its file and clears its unsaved mark. When writing fails, the hole stays unsaved and
## the failure, with the file and the reason, is shown under the Save button and logged as an error, so it
## also reaches the editor's Output panel when the editor saves.
func save(a_hole: HoleData) -> Error:
	if not can_save(a_hole):
		return ERR_FILE_BAD_PATH
	var error := _write(a_hole)
	save_message.text = "" if error == OK else save_failure(a_hole.resource_path, error)
	_refresh()
	return error


## Saves every unsaved hole that has a file of its own. Returns a failure message per hole that could not
## be written (see save()), so none when everything was saved; the message under Save lists them all.
func save_all() -> PackedStringArray:
	var failures := PackedStringArray()
	for a_hole: HoleData in _unsaved.keys():
		if can_save(a_hole):
			var error := _write(a_hole)
			if error != OK:
				failures.append(save_failure(a_hole.resource_path, error))
	save_message.text = "\n".join(failures)
	_refresh()
	return failures


## What a failed save says: the file and the reason.
static func save_failure(path: String, error: Error) -> String:
	return "Could not save %s: %s" % [path, error_string(error)]


## What the editor asks before closing with unsaved holes, or "" with none. Lists every unsaved hole: those
## with a file of their own by path (saving writes them), the others by path or name, as ones the tool
## cannot save, so their edits are not lost without a warning.
func unsaved_status() -> String:
	var saveable := PackedStringArray()
	var others := PackedStringArray()
	for a_hole: HoleData in _unsaved:
		if can_save(a_hole):
			saveable.append(a_hole.resource_path)
		else:
			others.append(a_hole.resource_path if not a_hole.resource_path.is_empty() else a_hole.hole_name)
	if saveable.is_empty() and others.is_empty():
		return ""
	var lines := PackedStringArray()
	if not saveable.is_empty():
		lines.append("Save changes to these holes before closing?")
		lines.append_array(saveable)
	if not others.is_empty():
		lines.append("These holes have unsaved changes that the course tool cannot save, as they are not files of their own:")
		lines.append_array(others)
	return "\n".join(lines)


## Writes `a_hole` to its file: clears its unsaved mark, or logs the failure. The callers show the message.
func _write(a_hole: HoleData) -> Error:
	var error := ResourceSaver.save(a_hole)
	if error == OK:
		_unsaved.erase(a_hole)
	else:
		push_error("Course tool: " + save_failure(a_hole.resource_path, error))
	return error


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


## Records the edit of `a_hole`'s `property` from `before` to `after` as one undo step, which also marks the
## hole unsaved when it is done, undone or redone. With `apply`, committing sets the property and marks the
## hole; without, the edit is already made and marked.
func _record(action_name: String, a_hole: HoleData, property: StringName, before: Variant, after: Variant,
		apply: bool) -> void:
	# A stroke can end while the panel is being freed, after its own history is gone.
	if undo_redo == null:
		return
	_start_action(action_name)
	undo_redo.call(&"add_do_property", a_hole, property, after)
	undo_redo.call(&"add_undo_property", a_hole, property, before)
	_add_marks(a_hole)
	undo_redo.call(&"commit_action", apply)


## Starts an action. In the editor's history: the global one, whatever scene is open or wherever the hole
## lives (the panel, outside any scene, as context, and the history fixed), and without marking it unsaved,
## as the tool tracks unsaved holes itself.
func _start_action(action_name: String) -> void:
	if undo_redo is UndoRedo:
		(undo_redo as UndoRedo).create_action(action_name)
	else:
		undo_redo.call(&"create_action", action_name, UndoRedo.MERGE_DISABLE, self, false, false)
		undo_redo.call(&"force_fixed_history")


## Adds the do and undo calls that mark `a_hole` unsaved: the step's own hole, not the one shown then.
func _add_marks(a_hole: HoleData) -> void:
	if undo_redo is UndoRedo:
		var history := undo_redo as UndoRedo
		history.add_do_method(_mark_unsaved.bind(a_hole))
		history.add_undo_method(_mark_unsaved.bind(a_hole))
	else:
		undo_redo.call(&"add_do_method", self, &"_mark_unsaved", a_hole)
		undo_redo.call(&"add_undo_method", self, &"_mark_unsaved", a_hole)


func _mark_unsaved(a_hole: HoleData) -> void:
	if a_hole != null:
		_unsaved[a_hole] = true
	_refresh()


## Brings the controls in line with the hole: resize buttons that would change nothing (a size limit)
## are disabled, the par shown is the hole's, the checks list its problems.
func _refresh() -> void:
	if view == null:
		return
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
