class_name CourseView
extends Node2D
## Draws the hole grid, ball, aiming beam and power bar, and reports taps on tiles.
## All positions are in tile units; a tile's centre is at cell + 0.5.

signal tile_tapped(cell: Vector2i)

const GRID_LINE := Color(0, 0, 0, 0.12)
const OUT_OF_RANGE_SHADE := Color(0, 0, 0, 0.3)
const TARGET_COLOR := Color(1.0, 0.85, 0.2)
const BEAM_COLOR := Color(1, 1, 1, 0.9)
const POWER_COLOR := Color(1.0, 0.3, 0.2)
const TREE_COLOR := Color("24501f")
const TREE_HIGHLIGHT := Color("2f6a28")

var hole: HoleData
var tile_size := 80.0

var ball_pos := Vector2.ZERO
var ball_height := 0.0 ## 0 = on the ground, 1 = top of a full shot's arc.
var range_radius := 0.0 ## Tiles further than this are dimmed; 0 turns dimming off.
var target_cell := Vector2i(-1, -1)
var beam_visible := false
var beam_angle := 0.0
var beam_length := 0.0
var target_distance := 0.0
var power_visible := false
var power := 0.0


func _process(_delta: float) -> void:
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if hole == null:
		return
	if event is InputEventScreenTouch and event.pressed:
		var local := to_local(event.position)
		var cell := Vector2i((local / tile_size).floor())
		if hole.is_inside(cell):
			get_viewport().set_input_as_handled()
			tile_tapped.emit(cell)


func _draw() -> void:
	if hole == null:
		return
	var ts := tile_size
	for y in hole.height():
		for x in hole.width():
			var kind := hole.get_tile(Vector2i(x, y))
			var rect := Rect2(x * ts, y * ts, ts, ts)
			draw_rect(rect, TileKind.COLORS[kind])
			_draw_decoration(kind, rect)

	var size_px := Vector2(hole.width(), hole.height()) * ts
	for x in hole.width() + 1:
		draw_line(Vector2(x * ts, 0), Vector2(x * ts, size_px.y), GRID_LINE, 1.0)
	for y in hole.height() + 1:
		draw_line(Vector2(0, y * ts), Vector2(size_px.x, y * ts), GRID_LINE, 1.0)

	# Dim tiles that are out of range, so the reachable ones stand out.
	if range_radius > 0.0:
		for y in hole.height():
			for x in hole.width():
				if (Vector2(x, y) + Vector2(0.5, 0.5)).distance_to(ball_pos) > range_radius + 0.01:
					draw_rect(Rect2(x * ts, y * ts, ts, ts), OUT_OF_RANGE_SHADE)

	var origin := ball_pos * ts
	if hole.is_inside(target_cell):
		draw_rect(Rect2(Vector2(target_cell) * ts, Vector2(ts, ts)).grow(-3.0), TARGET_COLOR, false, 6.0)

	if beam_visible:
		var dir := Vector2.from_angle(beam_angle)
		draw_line(origin, origin + dir * beam_length * ts, BEAM_COLOR, 4.0, true)
		draw_circle(origin + dir * target_distance * ts, ts * 0.1, TARGET_COLOR, true, -1.0, true)
		if power_visible:
			var p := origin + dir * power * ts
			var side := dir.orthogonal() * ts * 0.35
			draw_line(p - side, p + side, POWER_COLOR, 10.0, true)

	_draw_ball(origin)


func _draw_decoration(kind: TileKind.Type, rect: Rect2) -> void:
	var c := rect.get_center()
	var ts := rect.size.x
	match kind:
		TileKind.Type.TREES:
			draw_circle(c, ts * 0.42, TREE_COLOR, true, -1.0, true)
			draw_circle(c - Vector2(ts, ts) * 0.08, ts * 0.22, TREE_HIGHLIGHT, true, -1.0, true)
		TileKind.Type.TEE:
			draw_circle(c - Vector2(ts * 0.25, 0), ts * 0.07, Color.WHITE, true, -1.0, true)
			draw_circle(c + Vector2(ts * 0.25, 0), ts * 0.07, Color.WHITE, true, -1.0, true)
		TileKind.Type.HOLE:
			var cup := c + Vector2(0, ts * 0.2)
			draw_circle(cup, ts * 0.14, Color("1b1b1b"), true, -1.0, true)
			var top := cup - Vector2(0, ts * 0.6)
			draw_line(cup, top, Color.WHITE, 3.0, true)
			draw_colored_polygon(PackedVector2Array([top, top + Vector2(ts * 0.35, ts * 0.12), top + Vector2(0, ts * 0.24)]), Color("e24b4a"))
		TileKind.Type.OUT_OF_BOUNDS:
			draw_line(rect.position + Vector2(0, ts), rect.position + Vector2(ts, 0), Color(1, 1, 1, 0.35), 2.0)


func _draw_ball(ground: Vector2) -> void:
	var r := tile_size * 0.18
	draw_circle(ground + Vector2(2, 3), r, Color(0, 0, 0, 0.35), true, -1.0, true)
	var pos := ground - Vector2(0, ball_height * tile_size * 1.2)
	var radius := r * (1.0 + 0.5 * ball_height)
	draw_circle(pos, radius + 2.0, Color(0, 0, 0, 0.6), true, -1.0, true)
	draw_circle(pos, radius, Color.WHITE, true, -1.0, true)
