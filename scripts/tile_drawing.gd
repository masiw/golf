class_name TileDrawing
extends RefCounted
## Draws tiles and grid lines into any canvas item, so the game and the course tool look the same.
## The fill comes from TileKind.COLORS; the decorations on top tell apart tiles that share a colour.
##
## Like every CanvasItem.draw_* call, these only work while `canvas` is in its own _draw().

const GRID_LINE := Color(0, 0, 0, 0.12)
const TREE_COLOR := Color("24501f")
const TREE_HIGHLIGHT := Color("2f6a28")
const TEE_MARKER_COLOR := Color.WHITE
const CUP_COLOR := Color("1b1b1b")
const FLAGPOLE_COLOR := Color.WHITE
const FLAG_COLOR := Color("e24b4a")
const OUT_OF_BOUNDS_STROKE := Color(1, 1, 1, 0.35)


## Draws a tile of `type` filling the square `rect`: its colour, then its decoration scaled to the rect.
## Only works from `canvas`'s own _draw().
static func draw_tile(canvas: CanvasItem, type: TileKind.Type, rect: Rect2) -> void:
	canvas.draw_rect(rect, TileKind.COLORS[type])
	var c := rect.get_center()
	var ts := rect.size.x
	match type:
		TileKind.Type.TREES:
			canvas.draw_circle(c, ts * 0.42, TREE_COLOR, true, -1.0, true)
			canvas.draw_circle(c - Vector2(ts, ts) * 0.08, ts * 0.22, TREE_HIGHLIGHT, true, -1.0, true)
		TileKind.Type.TEE:
			canvas.draw_circle(c - Vector2(ts * 0.25, 0), ts * 0.07, TEE_MARKER_COLOR, true, -1.0, true)
			canvas.draw_circle(c + Vector2(ts * 0.25, 0), ts * 0.07, TEE_MARKER_COLOR, true, -1.0, true)
		TileKind.Type.HOLE:
			var cup := c + Vector2(0, ts * 0.2)
			canvas.draw_circle(cup, ts * 0.14, CUP_COLOR, true, -1.0, true)
			var top := cup - Vector2(0, ts * 0.6)
			canvas.draw_line(cup, top, FLAGPOLE_COLOR, 3.0, true)
			canvas.draw_colored_polygon(PackedVector2Array([top, top + Vector2(ts * 0.35, ts * 0.12), top + Vector2(0, ts * 0.24)]), FLAG_COLOR)
		TileKind.Type.OUT_OF_BOUNDS:
			canvas.draw_line(rect.position + Vector2(0, ts), rect.position + Vector2(ts, 0), OUT_OF_BOUNDS_STROKE, 2.0)


## Draws thin lines between and around the cells of a `grid_size` grid that fills `rect`.
## Only works from `canvas`'s own _draw().
static func draw_grid_lines(canvas: CanvasItem, rect: Rect2, grid_size: Vector2i) -> void:
	if grid_size.x <= 0 or grid_size.y <= 0:
		return
	var cell := rect.size / Vector2(grid_size)
	for x in grid_size.x + 1:
		var px := rect.position.x + x * cell.x
		canvas.draw_line(Vector2(px, rect.position.y), Vector2(px, rect.end.y), GRID_LINE, 1.0)
	for y in grid_size.y + 1:
		var py := rect.position.y + y * cell.y
		canvas.draw_line(Vector2(rect.position.x, py), Vector2(rect.end.x, py), GRID_LINE, 1.0)
