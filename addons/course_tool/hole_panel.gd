@tool
extends VBoxContainer
## The course tool's Course tab: a toolbar (palette, resize, par, Save) above the hole view.
##
## Built in code, with no file access until a hole is saved, so it can be created in headless editor runs.
## Tracks which holes have unsaved edits made here, by resource, so the mark stays with its hole when
## another one is shown. Edits made elsewhere (inspector, text editor) are the editor's to track.

const HoleView := preload("res://addons/course_tool/hole_view.gd")
const HoleEdit := preload("res://addons/course_tool/hole_edit.gd")

## The par values that can be chosen.
const PARS: Array[int] = [3, 4, 5]
const _SWATCH_PX := 16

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
var par_buttons: Dictionary[int, Button] = {}
## Shows the hole's par as it is, also outside PARS.
var par_label: Label
var save_button: Button

## The holes with unsaved edits made in the tool.
var _unsaved: Dictionary[HoleData, bool] = {}
## The edit each resize button makes, by its key in resize_buttons.
var _resizes: Dictionary[StringName, Callable] = {}


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var toolbar := HFlowContainer.new()
	add_child(toolbar)

	var palette := ButtonGroup.new()
	for type: TileKind.Type in TileKind.NAMES:
		var button := Button.new()
		button.toggle_mode = true
		button.button_group = palette
		button.text = TileKind.NAMES[type]
		button.icon = _swatch(TileKind.COLORS[type])
		button.tooltip_text = "Paint %s (%s)" % [TileKind.NAMES[type], TileKind.CHAR_TO_TYPE.find_key(type)]
		button.pressed.connect(_on_palette_pressed.bind(type))
		toolbar.add_child(button)
		palette_buttons[type] = button
	toolbar.add_child(VSeparator.new())

	for side: String in ["top", "bottom", "left", "right"]:
		for add: bool in [true, false]:
			var key := StringName(("add_" if add else "remove_") + side)
			var button := Button.new()
			button.text = ("+ " if add else "− ") + side.capitalize()
			button.tooltip_text = "%s a %s at the %s" % ["Add" if add else "Remove",
					"row" if side in ["top", "bottom"] else "column", side]
			button.pressed.connect(_on_resize_pressed.bind(key))
			toolbar.add_child(button)
			resize_buttons[key] = button
			_resizes[key] = _resize_edit(side, add)
	toolbar.add_child(VSeparator.new())

	par_label = Label.new()
	toolbar.add_child(par_label)
	var pars := ButtonGroup.new()
	pars.allow_unpress = false
	for par in PARS:
		var button := Button.new()
		button.toggle_mode = true
		button.button_group = pars
		button.text = str(par)
		button.tooltip_text = "Set par to %d" % par
		button.pressed.connect(_on_par_pressed.bind(par))
		toolbar.add_child(button)
		par_buttons[par] = button
	toolbar.add_child(VSeparator.new())

	save_button = Button.new()
	save_button.text = "Save"
	save_button.tooltip_text = "Save the hole to its file"
	save_button.pressed.connect(func() -> void: save(hole))
	toolbar.add_child(save_button)

	view = HoleView.new()
	view.edited.connect(_mark_unsaved)
	add_child(view)
	palette_buttons[view.paint_type].set_pressed_no_signal(true)
	_refresh()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_ENTER_TREE:
			_listen(true)
		NOTIFICATION_EXIT_TREE:
			_listen(false)


## Whether `a_hole` has edits made in the tool that are not saved.
func is_unsaved(a_hole: HoleData) -> bool:
	return _unsaved.has(a_hole)


## Whether `a_hole` is a file of its own, which the tool can save it to.
func can_save(a_hole: HoleData) -> bool:
	return a_hole != null and not a_hole.resource_path.is_empty() and not a_hole.resource_path.contains("::")


## Writes `a_hole` to its file and clears its unsaved mark.
func save(a_hole: HoleData) -> Error:
	if not can_save(a_hole):
		return ERR_FILE_BAD_PATH
	var error := ResourceSaver.save(a_hole)
	if error == OK:
		_unsaved.erase(a_hole)
		_refresh()
	return error


## Saves every unsaved hole that has a file of its own.
func save_all() -> void:
	for a_hole: HoleData in _unsaved.keys():
		if can_save(a_hole):
			save(a_hole)


## The files of the unsaved holes that can be saved.
func unsaved_paths() -> PackedStringArray:
	var paths := PackedStringArray()
	for a_hole: HoleData in _unsaved:
		if can_save(a_hole):
			paths.append(a_hole.resource_path)
	return paths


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
	var rows: PackedStringArray = _resizes[key].call(hole.rows)
	if rows != hole.rows:
		hole.rows = rows
		_mark_unsaved()


func _on_par_pressed(par: int) -> void:
	if hole == null:
		return
	if hole.par != par:
		hole.par = par
		_mark_unsaved()
	_refresh()


func _mark_unsaved() -> void:
	if hole != null:
		_unsaved[hole] = true
	_refresh()


## Brings the controls in line with the hole: resize buttons that would change nothing (a size limit)
## are disabled, the par shown is the hole's.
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


func _listen(on: bool) -> void:
	if hole == null:
		return
	var connected := hole.changed.is_connected(_refresh)
	if on and not connected:
		hole.changed.connect(_refresh)
	elif not on and connected:
		hole.changed.disconnect(_refresh)


static func _swatch(color: Color) -> Texture2D:
	var image := Image.create_empty(_SWATCH_PX, _SWATCH_PX, false, Image.FORMAT_RGB8)
	image.fill(color)
	return ImageTexture.create_from_image(image)
