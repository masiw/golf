@tool
extends Control
## The course tool's view of one hole: its name, size and grid, with tiles drawn as the game
## draws them (TileDrawing). Pressing and dragging with the left button paints cells with `paint_type`.
##
## Reads the rows itself rather than through HoleData's methods, so a hole that breaks the format
## (rows of different widths, unknown characters, no rows) is still shown as far as it goes.
## Follows the hole's `changed` signal, so edits made elsewhere show without selecting it again.

## Emitted after painting changed the hole's rows.
signal edited
## Emitted when a stroke ends that changed the rows of `stroke_hole`, with its rows before and after the stroke.
## A stroke ends when the button is released (also outside the view), when another hole is shown, when
## the view leaves the tree and when end_stroke() is called.
signal stroke_finished(stroke_hole: HoleData, before: PackedStringArray, after: PackedStringArray)

const HoleEdit := preload("res://addons/course_tool/hole_edit.gd")

## For a character that is not a tile type. No tile type uses it.
const UNKNOWN_COLOR := Color("ff00ff")
## cell_type() of an unknown character or a cell without a tile.
const NO_TYPE := -1
const _BACKGROUND := Color("1d2229")
const _EMPTY_CELL := Color("2b323b")
const _TEXT := Color("e0e0e0")
const _MARGIN := 16.0
const _NO_CELL := Vector2i(-1, -1)

## The hole shown, or null for none.
var hole: HoleData:
	set(value):
		if value == hole:
			return
		end_stroke()
		_listen(false)
		hole = value
		_listen(is_inside_tree())
		queue_redraw()

## The tile type pressing on a cell paints.
var paint_type := TileKind.Type.FAIRWAY

## Whether the title marks the hole as unsaved. Set by the panel, which tracks it.
var unsaved := false:
	set(value):
		unsaved = value
		queue_redraw()

## Space kept free on every side of the grid, for controls placed around it (the panel's resize buttons).
var grid_margin := 0.0:
	set(value):
		grid_margin = value
		queue_redraw()

## Whether a stroke is being painted: the left button was pressed on a cell and is still held.
## Kept apart from _stroke_cell, which may be any cell off the grid, _NO_CELL's (-1, -1) included.
var _stroking := false
## The cell under the pointer at the last event of the stroke.
var _stroke_cell := Vector2i.ZERO
## The hole's rows when the stroke started.
var _stroke_start := PackedStringArray()


## Where the grid is drawn: its top-left corner and the pixels per cell.
class Layout:
	var origin := Vector2.ZERO
	var cell_px := 1


func _ready() -> void:
	# The editor's main screen is a container, which sizes the view by these flags. The anchors fill
	# the parent should it ever be a plain Control.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_ENTER_TREE:
			_listen(true)
		# So a hole that outlives the view doesn't keep calling into it.
		NOTIFICATION_EXIT_TREE:
			end_stroke()
			_listen(false)
		NOTIFICATION_RESIZED:
			queue_redraw()


## The name of the shown hole, or "" with none.
func shown_name() -> String:
	return hole.hole_name if hole != null else ""


## Width (the widest row) and height (the number of rows) in tiles.
func shown_size() -> Vector2i:
	if hole == null:
		return Vector2i.ZERO
	var width := 0
	for row in hole.rows:
		width = maxi(width, row.length())
	return Vector2i(width, hole.rows.size())


## Whether the cell has a character in its row. Cells past the end of a short row have none.
func has_tile(cell: Vector2i) -> bool:
	return hole != null and cell.y >= 0 and cell.y < hole.rows.size() \
			and cell.x >= 0 and cell.x < hole.rows[cell.y].length()


## The colour of the cell's tile type, UNKNOWN_COLOR for an unknown character,
## and transparent for a cell without a tile.
func cell_color(cell: Vector2i) -> Color:
	if not has_tile(cell):
		return Color.TRANSPARENT
	var c := hole.rows[cell.y][cell.x]
	if not TileKind.CHAR_TO_TYPE.has(c):
		return UNKNOWN_COLOR
	return TileKind.COLORS[TileKind.CHAR_TO_TYPE[c]]


## The cell's TileKind.Type, or NO_TYPE for an unknown character or a cell without a tile.
## Not through TileKind.from_char(), which turns unknown characters into out of bounds.
func cell_type(cell: Vector2i) -> int:
	if not has_tile(cell):
		return NO_TYPE
	return TileKind.CHAR_TO_TYPE.get(hole.rows[cell.y][cell.x], NO_TYPE)


## The cell under `point` (in the view's coordinates), which may be outside the grid or past the end
## of a short row: check it with has_tile(). _NO_CELL with no hole or an empty grid.
func cell_at(point: Vector2) -> Vector2i:
	var layout := _layout()
	if layout == null:
		return _NO_CELL
	return Vector2i(((point - layout.origin) / layout.cell_px).floor())


## Where the grid is drawn, in the view's coordinates. With no grid, an empty rectangle where its top
## centre would be.
func grid_rect() -> Rect2:
	var layout := _layout()
	if layout == null:
		return Rect2(Vector2(floorf(size.x / 2.0), _grid_top()), Vector2.ZERO)
	return Rect2(layout.origin, Vector2(shown_size() * layout.cell_px))


## The centre of `cell` in the view's coordinates, or the view's top-left corner with no grid.
func cell_center(cell: Vector2i) -> Vector2:
	var layout := _layout()
	if layout == null:
		return Vector2.ZERO
	return layout.origin + (Vector2(cell) + Vector2(0.5, 0.5)) * layout.cell_px


func _gui_input(event: InputEvent) -> void:
	if hole == null:
		return
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		# A press while stroking means the release was missed: that stroke ends first.
		end_stroke()
		if not button.pressed:
			return
		var cell := cell_at(button.position)
		if has_tile(cell):
			_stroking = true
			_stroke_cell = cell
			_stroke_start = hole.rows
			_paint([cell])
			accept_event()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _stroking:
		if not (motion.button_mask & MOUSE_BUTTON_MASK_LEFT):
			# The release happened outside the view.
			end_stroke()
			return
		var cell := cell_at(motion.position)
		if cell != _stroke_cell:
			_paint(HoleEdit.line(_stroke_cell, cell))
			_stroke_cell = cell
		accept_event()


## Ends the stroke, if one is being painted, and reports it when it changed the rows. The panel calls it
## before recording another edit, so a stroke still held is recorded first and keeps its own step.
func end_stroke() -> void:
	if not _stroking:
		return
	_stroking = false
	if hole != null and hole.rows != _stroke_start:
		stroke_finished.emit(hole, _stroke_start, hole.rows)


## Paints `cells` with paint_type in one rows assignment, and only when that changes the rows.
func _paint(cells: Array[Vector2i]) -> void:
	var c: String = TileKind.CHAR_TO_TYPE.find_key(paint_type)
	var rows := hole.rows
	for cell in cells:
		rows = HoleEdit.paint(rows, cell, c)
	if rows != hole.rows:
		hole.rows = rows
		edited.emit()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), _BACKGROUND)
	if hole == null:
		return
	var font := get_theme_default_font()
	var font_size := get_theme_default_font_size()
	var grid_size := shown_size()
	var title := "%s%s    %d × %d" % [shown_name(), "  (unsaved)" if unsaved else "", grid_size.x, grid_size.y]
	draw_string(font, Vector2(_MARGIN, _MARGIN + font.get_ascent(font_size)), title,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, _TEXT)
	var layout := _layout()
	if layout == null:
		return
	var grid_px := Vector2(grid_size * layout.cell_px)
	draw_rect(Rect2(layout.origin, grid_px), _EMPTY_CELL)
	for y in grid_size.y:
		for x in hole.rows[y].length():
			var cell := Vector2i(x, y)
			var rect := Rect2(layout.origin + Vector2(cell * layout.cell_px), Vector2(layout.cell_px, layout.cell_px))
			var type := cell_type(cell)
			if type == NO_TYPE:
				draw_rect(rect, UNKNOWN_COLOR)
			else:
				TileDrawing.draw_tile(self, type as TileKind.Type, rect)
	TileDrawing.draw_grid_lines(self, Rect2(layout.origin, grid_px), grid_size)


## Where the grid goes, below the title, centred and with grid_margin free around it, or null with no hole
## or an empty grid. Used by drawing, cell_at() and grid_rect(), so they cannot disagree.
func _layout() -> Layout:
	var grid_size := shown_size()
	if grid_size.x == 0 or grid_size.y == 0:
		return null
	var top := _grid_top()
	var available := Vector2(size.x - (_MARGIN + grid_margin) * 2.0, size.y - top - _MARGIN - grid_margin)
	var layout := Layout.new()
	# Whole pixels per cell, so the grid stays crisp.
	layout.cell_px = maxi(1, floori(minf(available.x / grid_size.x, available.y / grid_size.y)))
	layout.origin = Vector2(floorf((size.x - grid_size.x * layout.cell_px) / 2.0), top)
	return layout


## The top edge of the grid: below the title and grid_margin.
func _grid_top() -> float:
	return _MARGIN * 2.0 + get_theme_default_font().get_height(get_theme_default_font_size()) + grid_margin


func _listen(on: bool) -> void:
	if hole == null:
		return
	var connected := hole.changed.is_connected(_on_hole_changed)
	if on and not connected:
		hole.changed.connect(_on_hole_changed)
	elif not on and connected:
		hole.changed.disconnect(_on_hole_changed)


func _on_hole_changed() -> void:
	queue_redraw()
