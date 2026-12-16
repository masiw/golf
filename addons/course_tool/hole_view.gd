@tool
extends Control
## The course tool's read-only view of one hole: its name, size and grid, with tiles drawn as the game
## draws them (TileDrawing).
##
## Reads the rows itself rather than through HoleData's methods, so a hole that breaks the format
## (rows of different widths, unknown characters, no rows) is still shown as far as it goes.
## Follows the hole's `changed` signal, so edits made elsewhere show without selecting it again.

## For a character that is not a tile type. No tile type uses it.
const UNKNOWN_COLOR := Color("ff00ff")
## cell_type() of an unknown character or a cell without a tile.
const NO_TYPE := -1
const _BACKGROUND := Color("1d2229")
const _EMPTY_CELL := Color("2b323b")
const _TEXT := Color("e0e0e0")
const _MARGIN := 16.0

## The hole shown, or null for none.
var hole: HoleData:
	set(value):
		if value == hole:
			return
		_listen(false)
		hole = value
		_listen(is_inside_tree())
		queue_redraw()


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


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), _BACKGROUND)
	if hole == null:
		return
	var font := get_theme_default_font()
	var font_size := get_theme_default_font_size()
	var grid_size := shown_size()
	var title := "%s    %d × %d" % [shown_name(), grid_size.x, grid_size.y]
	var line_height := font.get_height(font_size)
	draw_string(font, Vector2(_MARGIN, _MARGIN + font.get_ascent(font_size)), title,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, _TEXT)
	if grid_size.x == 0 or grid_size.y == 0:
		return
	var top := _MARGIN * 2.0 + line_height
	var available := Vector2(size.x - _MARGIN * 2.0, size.y - top - _MARGIN)
	# Whole pixels per cell, so the grid stays crisp.
	var cell_px := maxi(1, floori(minf(available.x / grid_size.x, available.y / grid_size.y)))
	var grid_px := Vector2(grid_size * cell_px)
	var origin := Vector2(floorf((size.x - grid_px.x) / 2.0), top)
	draw_rect(Rect2(origin, grid_px), _EMPTY_CELL)
	for y in grid_size.y:
		for x in hole.rows[y].length():
			var cell := Vector2i(x, y)
			var rect := Rect2(origin + Vector2(cell * cell_px), Vector2(cell_px, cell_px))
			var type := cell_type(cell)
			if type == NO_TYPE:
				draw_rect(rect, UNKNOWN_COLOR)
			else:
				TileDrawing.draw_tile(self, type as TileKind.Type, rect)
	TileDrawing.draw_grid_lines(self, Rect2(origin, grid_px), grid_size)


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
