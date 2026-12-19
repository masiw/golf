class_name DevMenu
extends Control
## The dev menu, for the developer only: only debug builds add it (#106).
## A bar at the top shows the variants that are on and opens the menu, which switches variants and moves between
## holes and courses. It only reports what was chosen; the game acts on it.

signal variants_changed
## `step` holes on: -1 back, 0 replays the hole, 1 on.
signal jump_requested(step: int)
## Restart on course `index` (0-based).
signal restart_requested(index: int)

const BACKGROUND := Color("1c241e")

var variants: Variants
var open_button: Button
var panel: PanelContainer
var _box: VBoxContainer
var _course_buttons: Array[Button] = []
## Each variant's button, with the function that gives its text.
var _rows: Dictionary[Button, Callable] = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	open_button = _button("", 28, toggle)
	open_button.flat = true
	open_button.custom_minimum_size.y = 0
	open_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	open_button.offset_left = 24
	open_button.offset_right = -24
	open_button.offset_top = 16
	open_button.offset_bottom = 90
	add_child(open_button)

	panel = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := StyleBoxFlat.new()
	background.bg_color = BACKGROUND
	panel.add_theme_stylebox_override("panel", background)
	panel.hide()
	add_child(panel)
	var margin := MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 60 if side in ["left", "right"] else 120)
	panel.add_child(margin)
	# Scrolls when the courses don't fit; dragging on the buttons scrolls too, on touch.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 20)
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	scroll.add_child(_box)

	var title := Label.new()
	title.text = "Dev menu (debug builds only). Tap a variant to change it; it applies from the next shot."
	title.autowrap_mode = TextServer.AUTOWRAP_WORD
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(title)
	_variant_row(func() -> String: return "Cup: " + Variants.CUP_NAMES[variants.cup],
			func() -> void: variants.cup = (variants.cup + 1) % Variants.CUP_RADIUS.size())
	_variant_row(func() -> String: return "Club speed: " + Variants.SPEED_NAMES[variants.speed],
			func() -> void: variants.speed = (variants.speed + 1) % Variants.CLUB_SPEED.size())
	_variant_row(func() -> String: return "Roll: " + Variants.ROLL_NAMES[variants.roll],
			func() -> void: variants.roll = (variants.roll + 1) % Variants.ROLL.size())
	_variant_row(func() -> String: return "Random scatter: " + Variants.SCATTER_NAMES[variants.scatter],
			func() -> void: variants.scatter = (variants.scatter + 1) % Variants.SCATTER.size())
	for entry: Array in [["Replay this hole", 0], ["Previous hole", -1], ["Next hole (a skipped hole counts as par)", 1]]:
		_box.add_child(_button(entry[0], 36, _choose.bind(jump_requested, entry[1])))
	_box.add_child(_button("Close", 36, toggle))
	_refresh()


## Adds a restart button per course in `list`, above Close.
func set_courses(list: CourseList) -> void:
	for button in _course_buttons:
		button.queue_free()
	_course_buttons.clear()
	for i in list.courses.size():
		var button := _button("Restart on " + list.courses[i].course_name, 36, _choose.bind(restart_requested, i))
		_box.add_child(button)
		_box.move_child(button, _box.get_child_count() - 2)
		_course_buttons.append(button)


func toggle() -> void:
	panel.visible = not panel.visible
	_refresh()


func _choose(action: Signal, value: int) -> void:
	panel.hide()
	action.emit(value)


func _variant_row(label: Callable, change: Callable) -> void:
	var button := _button(label.call(), 36, func() -> void: pass)
	button.pressed.connect(func() -> void:
		change.call()
		_refresh()
		variants_changed.emit())
	_box.add_child(button)
	_rows[button] = label


func _refresh() -> void:
	for button: Button in _rows:
		button.text = _rows[button].call()
	open_button.text = "Dev  ·  variants: " + variants.summary()


func _button(text: String, font_size: int, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	# Long texts, such as a course's name, end in "…" instead of widening the menu past the screen.
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = 110
	button.add_theme_font_size_override("font_size", font_size)
	button.pressed.connect(action)
	return button
