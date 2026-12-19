class_name CourseView
extends Node2D
## Draws the hole grid (tiles through TileDrawing), ball, aiming beam and power bar, and reports taps on tiles.
## All positions are in tile units; a tile's centre is at cell + 0.5.

signal tile_tapped(cell: Vector2i)

const OUT_OF_RANGE_SHADE := Color(0, 0, 0, 0.3)
const TARGET_COLOR := Color(1.0, 0.85, 0.2)
const BEAM_COLOR := Color(1, 1, 1, 0.9)
const POWER_COLOR := Color(1.0, 0.3, 0.2)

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
## Radius of the cup in tiles, drawn at that size in the middle of its tile. 0 draws the usual cup tile.
var cup_radius := 0.0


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
			var type := hole.get_tile(Vector2i(x, y))
			if type == TileKind.Type.HOLE and cup_radius > 0.0:
				_draw_small_cup(Rect2(x * ts, y * ts, ts, ts))
			else:
				TileDrawing.draw_tile(self, type, Rect2(x * ts, y * ts, ts, ts))
	var grid_size := Vector2i(hole.width(), hole.height())
	TileDrawing.draw_grid_lines(self, Rect2(Vector2.ZERO, Vector2(grid_size) * ts), grid_size)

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


## The cup at `cup_radius`, with its flag, on a green tile.
func _draw_small_cup(rect: Rect2) -> void:
	TileDrawing.draw_tile(self, TileKind.Type.GREEN, rect)
	var c := rect.get_center()
	var ts := rect.size.x
	draw_circle(c, ts * cup_radius, TileDrawing.CUP_COLOR, true, -1.0, true)
	var top := c - Vector2(0, ts * 0.8)
	draw_line(c, top, TileDrawing.FLAGPOLE_COLOR, 3.0, true)
	draw_colored_polygon(PackedVector2Array([top, top + Vector2(ts * 0.35, ts * 0.12), top + Vector2(0, ts * 0.24)]),
			TileDrawing.FLAG_COLOR)


func _draw_ball(ground: Vector2) -> void:
	var r := tile_size * 0.18
	draw_circle(ground + Vector2(2, 3), r, Color(0, 0, 0, 0.35), true, -1.0, true)
	var pos := ground - Vector2(0, ball_height * tile_size * 1.2)
	var radius := r * (1.0 + 0.5 * ball_height)
	draw_circle(pos, radius + 2.0, Color(0, 0, 0, 0.6), true, -1.0, true)
	draw_circle(pos, radius, Color.WHITE, true, -1.0, true)
