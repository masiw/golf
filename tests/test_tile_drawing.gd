extends "res://tests/gd_test.gd"
## The shared tile drawing. Headless runs can't check pixels, so this only checks that every tile type
## and the grid lines draw without errors; the look is a manual check in the game and the course tool.


## Draws one tile of every type in a row, with grid lines over them.
class TileRow:
	extends Node2D

	var draws := 0

	func _draw() -> void:
		var types := TileKind.Type.values()
		for i in types.size():
			TileDrawing.draw_tile(self, types[i], Rect2(i * 40.0, 0.0, 40.0, 40.0))
		TileDrawing.draw_grid_lines(self, Rect2(0.0, 0.0, types.size() * 40.0, 40.0), Vector2i(types.size(), 1))
		draws += 1


func test_every_tile_type_and_the_grid_lines_draw() -> void:
	var row: TileRow = add_node(TileRow.new())
	assert_true(await wait_until(func() -> bool: return row.draws > 0), "drew a frame")
	await _tree.process_frame
	await _tree.process_frame
