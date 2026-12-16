extends "res://tests/gd_test.gd"
## The course tool's editing rules (openspec/specs/course-tool: "Painting tiles", "Resizing the grid").

const HoleEdit := preload("res://addons/course_tool/hole_edit.gd")


func _rows(rows: Array[String]) -> PackedStringArray:
	return PackedStringArray(rows)


func test_paint_one_cell() -> void:
	var rows := _rows(["RRR", "RRR"])
	assert_eq(HoleEdit.paint(rows, Vector2i(1, 0), "F"), _rows(["RFR", "RRR"]))
	assert_eq(rows, _rows(["RRR", "RRR"]), "input unchanged")


func test_paint_over_an_unknown_character() -> void:
	assert_eq(HoleEdit.paint(_rows(["RQR"]), Vector2i(1, 0), "G"), _rows(["RGR"]))


func test_paint_with_the_same_type_gives_equal_rows() -> void:
	var rows := _rows(["RFR"])
	assert_eq(HoleEdit.paint(rows, Vector2i(1, 0), "F"), rows)


func test_paint_a_cell_without_a_tile() -> void:
	var rows := _rows(["RRR", "R"])
	for cell in [Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, 2)]:
		assert_eq(HoleEdit.paint(rows, cell, "B"), rows, "%s unchanged" % cell)
	assert_eq(HoleEdit.paint(_rows([]), Vector2i.ZERO, "B"), _rows([]), "no rows")


func test_line_of_a_single_cell() -> void:
	assert_eq(HoleEdit.line(Vector2i(2, 3), Vector2i(2, 3)), [Vector2i(2, 3)] as Array[Vector2i])


func test_line_in_all_eight_directions() -> void:
	var from := Vector2i(5, 5)
	for direction in [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1),
			Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]:
		var expected: Array[Vector2i] = []
		for i in 4:
			expected.append(from + direction * i)
		assert_eq(HoleEdit.line(from, from + direction * 3), expected, "towards %s" % direction)


func test_line_without_gaps() -> void:
	for to in [Vector2i(7, 2), Vector2i(-3, 6), Vector2i(-6, -1), Vector2i(2, -7)]:
		var cells := HoleEdit.line(Vector2i.ZERO, to)
		assert_eq(cells[0], Vector2i.ZERO, "starts at the first cell, towards %s" % to)
		assert_eq(cells[-1], to, "ends at the last cell, towards %s" % to)
		assert_eq(cells.size(), maxi(absi(to.x), absi(to.y)) + 1, "one cell per step, towards %s" % to)
		for i in range(1, cells.size()):
			var step := (cells[i] - cells[i - 1]).abs()
			assert_true(step.x <= 1 and step.y <= 1 and step != Vector2i.ZERO,
					"neighbouring cells %s and %s, towards %s" % [cells[i - 1], cells[i], to])


func test_add_and_remove_rows() -> void:
	var rows := _rows(["EF", "GH"])
	assert_eq(HoleEdit.add_row(rows, true), _rows(["RR", "EF", "GH"]), "added at the top")
	assert_eq(HoleEdit.add_row(rows, false), _rows(["EF", "GH", "RR"]), "added at the bottom")
	assert_eq(HoleEdit.remove_row(rows, true), _rows(["GH"]), "removed at the top")
	assert_eq(HoleEdit.remove_row(rows, false), _rows(["EF"]), "removed at the bottom")
	assert_eq(rows, _rows(["EF", "GH"]), "input unchanged")


func test_added_row_is_as_wide_as_the_widest_row() -> void:
	assert_eq(HoleEdit.add_row(_rows(["E", "GGG"]), true), _rows(["RRR", "E", "GGG"]))


func test_add_and_remove_columns() -> void:
	var rows := _rows(["EF", "GH"])
	assert_eq(HoleEdit.add_column(rows, true), _rows(["REF", "RGH"]), "added at the left")
	assert_eq(HoleEdit.add_column(rows, false), _rows(["EFR", "GHR"]), "added at the right")
	assert_eq(HoleEdit.remove_column(rows, true), _rows(["F", "H"]), "removed at the left")
	assert_eq(HoleEdit.remove_column(rows, false), _rows(["E", "G"]), "removed at the right")
	assert_eq(rows, _rows(["EF", "GH"]), "input unchanged")


func test_columns_even_out_rows_of_different_widths() -> void:
	var rows := _rows(["E", "GGG", "HH"])
	assert_eq(HoleEdit.add_column(rows, true), _rows(["RERR", "RGGG", "RHHR"]), "added at the left")
	assert_eq(HoleEdit.add_column(rows, false), _rows(["ERRR", "GGGR", "HHRR"]), "added at the right")
	assert_eq(HoleEdit.remove_column(rows, true), _rows(["RR", "GG", "HR"]), "removed at the left")
	assert_eq(HoleEdit.remove_column(rows, false), _rows(["ER", "GG", "HH"]), "removed at the right")


func test_smallest_size() -> void:
	var one_row := _rows(["EFG"])
	assert_eq(HoleEdit.remove_row(one_row, true), one_row, "last row at the top")
	assert_eq(HoleEdit.remove_row(one_row, false), one_row, "last row at the bottom")
	var one_column := _rows(["E", "F"])
	assert_eq(HoleEdit.remove_column(one_column, true), one_column, "last column at the left")
	assert_eq(HoleEdit.remove_column(one_column, false), one_column, "last column at the right")
	assert_eq(HoleEdit.remove_row(_rows([]), true), _rows([]), "no rows")
	assert_eq(HoleEdit.remove_column(_rows([]), true), _rows([]), "no columns")


func test_largest_size() -> void:
	var tall := PackedStringArray()
	for y in HoleEdit.MAX_SIZE.y:
		tall.append("RR")
	assert_eq(HoleEdit.add_row(tall, true), tall, "no row added at the top")
	assert_eq(HoleEdit.add_row(tall, false), tall, "no row added at the bottom")
	assert_eq(HoleEdit.add_column(tall, true).size(), HoleEdit.MAX_SIZE.y, "columns can still be added")
	var wide := _rows(["R".repeat(HoleEdit.MAX_SIZE.x), "R"])
	assert_eq(HoleEdit.add_column(wide, true), wide, "no column added at the left")
	assert_eq(HoleEdit.add_column(wide, false), wide, "no column added at the right")
	assert_eq(HoleEdit.add_row(wide, true).size(), 3, "rows can still be added")


func test_adding_to_a_hole_with_no_rows() -> void:
	for added in [HoleEdit.add_row(_rows([]), true), HoleEdit.add_row(_rows([]), false),
			HoleEdit.add_column(_rows([]), true), HoleEdit.add_column(_rows([]), false)]:
		assert_eq(added, _rows([HoleEdit.FILL]))
	assert_eq(HoleEdit.FILL, "R", "new tiles are rough")


func test_rows_never_leave_a_hole_without_tiles() -> void:
	assert_eq(HoleEdit.add_row(_rows([""]), true), _rows(["R", ""]), "added row has a tile, at the top")
	assert_eq(HoleEdit.add_row(_rows(["", ""]), false), _rows(["", "", "R"]), "added row has a tile, at the bottom")
	var last_tiles := _rows(["RR", ""])
	assert_eq(HoleEdit.remove_row(last_tiles, true), last_tiles, "the only row with tiles is kept")
	assert_eq(HoleEdit.remove_row(last_tiles, false), _rows(["RR"]), "an empty row can go")
	assert_eq(HoleEdit.remove_row(_rows(["", ""]), true), _rows([""]), "a hole with no tiles can still shrink")
