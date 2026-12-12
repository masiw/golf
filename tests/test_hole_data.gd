extends "res://tests/gd_test.gd"


func _hole(rows: Array[String]) -> HoleData:
	var hole := HoleData.new()
	hole.rows = PackedStringArray(rows)
	return hole


func test_size() -> void:
	var hole := _hole(["XXX", "XEX"])
	assert_eq(hole.width(), 3)
	assert_eq(hole.height(), 2)
	assert_eq(HoleData.new().width(), 0)


func test_get_tile_reads_row_then_column() -> void:
	var hole := _hole(["EF", "GH"])
	assert_eq(hole.get_tile(Vector2i(1, 0)), TileKind.Type.FAIRWAY)
	assert_eq(hole.get_tile(Vector2i(0, 1)), TileKind.Type.GREEN)


func test_outside_grid_is_out_of_bounds() -> void:
	var hole := _hole(["EF"])
	for cell in [Vector2i(-1, 0), Vector2i(2, 0), Vector2i(0, -1), Vector2i(0, 1)]:
		assert_false(hole.is_inside(cell), str(cell))
		assert_eq(hole.get_tile(cell), TileKind.Type.OUT_OF_BOUNDS, str(cell))


func test_find_tile() -> void:
	var hole := _hole(["XXX", "XHX", "XEX"])
	assert_eq(hole.find_tile(TileKind.Type.HOLE), Vector2i(1, 1))
	assert_eq(hole.find_tile(TileKind.Type.WATER), Vector2i(-1, -1))


## With several tees the round starts on the first, reading rows top to bottom, each left to right.
func test_find_tile_returns_the_first_in_reading_order() -> void:
	var hole := _hole(["XXE", "EXX"])
	assert_eq(hole.find_tile(TileKind.Type.TEE), Vector2i(2, 0))
