extends "res://tests/gd_test.gd"
## The course tool's hole view (openspec/specs/course-tool). The plugin around it only runs in the editor
## and is checked by hand.

const HoleView := preload("res://addons/course_tool/hole_view.gd")


func _hole(hole_name: String, rows: Array[String]) -> HoleData:
	var hole := HoleData.new()
	hole.hole_name = hole_name
	hole.rows = PackedStringArray(rows)
	return hole


func _view(hole: HoleData) -> HoleView:
	var view: HoleView = add_node(HoleView.new())
	view.hole = hole
	return view


func _assert_cells_match(view: HoleView, rows: Array[String], message: String) -> void:
	for y in rows.size():
		for x in rows[y].length():
			var cell := Vector2i(x, y)
			assert_true(view.has_tile(cell), "%s: %s has a tile" % [message, cell])
			assert_eq(view.cell_type(cell), TileKind.CHAR_TO_TYPE[rows[y][x]], "%s: type of %s" % [message, cell])
			assert_eq(view.cell_color(cell), TileKind.COLORS[TileKind.CHAR_TO_TYPE[rows[y][x]]],
					"%s: colour of %s" % [message, cell])


## Lets the view draw once, so drawing errors would show up in the test.
func _draw_frame() -> void:
	await _tree.process_frame
	await _tree.process_frame


func test_shows_name_size_and_tile_colours() -> void:
	var rows: Array[String] = ["XEX", "FRD", "CGH", "BWT"]
	var view := _view(_hole("Hole 3", rows))
	assert_eq(view.shown_name(), "Hole 3")
	assert_eq(view.shown_size(), Vector2i(3, 4))
	assert_eq(view.size, view.get_viewport_rect().size, "fills its parent")
	_assert_cells_match(view, rows, "shown")
	assert_false(view.has_tile(Vector2i(3, 0)), "right of the grid")
	assert_false(view.has_tile(Vector2i(0, 4)), "below the grid")
	assert_false(view.has_tile(Vector2i(-1, 0)), "left of the grid")
	await _draw_frame()


func test_follows_changes_to_the_shown_hole() -> void:
	var hole := _hole("Hole 1", ["XEX", "XHX"])
	var view := _view(hole)
	assert_true(hole.changed.is_connected(view._on_hole_changed), "listens to the shown hole")
	hole.hole_name = "Renamed"
	var rows: Array[String] = ["GGGG", "FFFF", "EEEE"]
	hole.rows = PackedStringArray(rows)
	assert_eq(view.shown_name(), "Renamed")
	assert_eq(view.shown_size(), Vector2i(4, 3))
	_assert_cells_match(view, rows, "after the change")
	await _draw_frame()


func test_stops_following_a_hole_no_longer_shown() -> void:
	var first := _hole("First", ["XEX"])
	var second := _hole("Second", ["GG", "HG"])
	var view := _view(first)
	view.hole = second
	assert_false(first.changed.is_connected(view._on_hole_changed), "stopped listening to the first hole")
	assert_true(second.changed.is_connected(view._on_hole_changed), "listens to the second hole")
	first.hole_name = "First renamed"
	first.rows = PackedStringArray(["XXXXX"])
	assert_eq(view.shown_name(), "Second")
	assert_eq(view.shown_size(), Vector2i(2, 2))


func test_stops_following_its_hole_when_it_leaves_the_tree() -> void:
	var hole := _hole("Hole 1", ["XEX"])
	var view := _view(hole)
	_tree.root.remove_child(view)
	assert_false(hole.changed.is_connected(view._on_hole_changed), "not listening outside the tree")
	_tree.root.add_child(view)
	assert_true(hole.changed.is_connected(view._on_hole_changed), "listening again inside the tree")


func test_rows_of_different_widths() -> void:
	var view := _view(_hole("Ragged", ["XE", "FFFF", "G"]))
	assert_eq(view.shown_size(), Vector2i(4, 3), "width of the widest row")
	assert_true(view.has_tile(Vector2i(3, 1)))
	assert_eq(view.cell_color(Vector2i(3, 1)), TileKind.COLORS[TileKind.Type.FAIRWAY])
	assert_eq(view.cell_color(Vector2i(1, 0)), TileKind.COLORS[TileKind.Type.TEE])
	for cell in [Vector2i(2, 0), Vector2i(3, 0), Vector2i(1, 2), Vector2i(3, 2)]:
		assert_false(view.has_tile(cell), "%s past the end of a short row" % cell)
		assert_eq(view.cell_type(cell), HoleView.NO_TYPE, "type of %s past the end of a short row" % cell)
	await _draw_frame()


func test_unknown_character() -> void:
	var view := _view(_hole("Typo", ["XQE"]))
	assert_true(view.has_tile(Vector2i(1, 0)))
	assert_eq(view.cell_color(Vector2i(1, 0)), HoleView.UNKNOWN_COLOR)
	assert_eq(view.cell_type(Vector2i(1, 0)), HoleView.NO_TYPE, "type of an unknown character")
	assert_eq(view.cell_type(Vector2i(2, 0)), TileKind.Type.TEE)
	for type: TileKind.Type in TileKind.COLORS:
		assert_ne(HoleView.UNKNOWN_COLOR, TileKind.COLORS[type], "colour of %s" % TileKind.NAMES[type])
	assert_eq(view.cell_color(Vector2i(2, 0)), TileKind.COLORS[TileKind.Type.TEE])
	await _draw_frame()


func test_no_rows() -> void:
	var view := _view(_hole("Empty", []))
	assert_eq(view.shown_name(), "Empty")
	assert_eq(view.shown_size(), Vector2i(0, 0))
	assert_false(view.has_tile(Vector2i(0, 0)))
	await _draw_frame()


func test_no_hole() -> void:
	var view := _view(null)
	assert_eq(view.shown_name(), "")
	assert_eq(view.shown_size(), Vector2i(0, 0))
	assert_false(view.has_tile(Vector2i(0, 0)))
	await _draw_frame()


# Painting ("Painting tiles"), through input events at cell centres taken from the view's layout.

func _press(view: HoleView, cell: Vector2i, pressed := true) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = view.cell_center(cell)
	view._gui_input(event)


func _move(view: HoleView, cell: Vector2i, held := true) -> void:
	var event := InputEventMouseMotion.new()
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	event.position = view.cell_center(cell)
	view._gui_input(event)


## Counts the view's `edited` signals and the hole's `changed` signals.
class Counter:
	var edited := 0
	var changed := 0

	func _init(view: Control, hole: HoleData) -> void:
		view.edited.connect(func() -> void: edited += 1)
		hole.changed.connect(func() -> void: changed += 1)


func test_cell_at_and_cell_center_agree() -> void:
	var view := _view(_hole("Hole", ["RRRR", "RRRR", "RRRR"]))
	for cell in [Vector2i(0, 0), Vector2i(3, 0), Vector2i(1, 2), Vector2i(3, 2)]:
		assert_eq(view.cell_at(view.cell_center(cell)), cell)
	assert_false(view.has_tile(view.cell_at(Vector2(1, 1))), "the corner of the view is not on the grid")


func test_painting_one_cell() -> void:
	var hole := _hole("Hole", ["RRR", "RRR"])
	var view := _view(hole)
	var counter := Counter.new(view, hole)
	view.paint_type = TileKind.Type.FAIRWAY
	_press(view, Vector2i(1, 1))
	_press(view, Vector2i(1, 1), false)
	assert_eq(hole.rows, PackedStringArray(["RRR", "RFR"]))
	assert_eq(counter.edited, 1, "edited once")
	await _draw_frame()


func test_painting_a_stroke_in_one_step() -> void:
	var hole := _hole("Hole", ["RRRRR", "RRRRR", "RRRRR", "RRRRR"])
	var view := _view(hole)
	var counter := Counter.new(view, hole)
	view.paint_type = TileKind.Type.BUNKER
	_press(view, Vector2i(0, 0))
	_move(view, Vector2i(3, 3))
	_press(view, Vector2i(3, 3), false)
	assert_eq(hole.rows, PackedStringArray(["BRRRR", "RBRRR", "RRBRR", "RRRBR"]))
	assert_eq(counter.changed, 2, "one rows assignment for the press and one for the motion")
	assert_eq(counter.edited, 2)
	# After the release, moving paints nothing, even with the button mask set.
	_move(view, Vector2i(4, 0))
	assert_eq(hole.rows, PackedStringArray(["BRRRR", "RBRRR", "RRBRR", "RRRBR"]), "stroke ended")


func test_moving_without_pressing() -> void:
	var hole := _hole("Hole", ["RRR", "RRR"])
	var view := _view(hole)
	var counter := Counter.new(view, hole)
	_move(view, Vector2i(0, 0), false)
	_move(view, Vector2i(2, 1), false)
	_move(view, Vector2i(1, 0))
	assert_eq(hole.rows, PackedStringArray(["RRR", "RRR"]))
	assert_eq(counter.changed, 0)
	assert_eq(counter.edited, 0)


func test_motion_without_the_button_ends_the_stroke() -> void:
	var hole := _hole("Hole", ["RRR", "RRR"])
	var view := _view(hole)
	view.paint_type = TileKind.Type.WATER
	_press(view, Vector2i(0, 0))
	_move(view, Vector2i(1, 0), false)
	_move(view, Vector2i(2, 0))
	assert_eq(hole.rows, PackedStringArray(["WRR", "RRR"]), "released outside the view")


func test_pressing_outside_the_grid() -> void:
	var hole := _hole("Ragged", ["RRR", "R"])
	var view := _view(hole)
	var counter := Counter.new(view, hole)
	view.paint_type = TileKind.Type.GREEN
	for cell in [Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 0), Vector2i(-1, 0), Vector2i(0, 2)]:
		_press(view, cell)
		_move(view, Vector2i(0, 0))
		_press(view, cell, false)
	assert_eq(hole.rows, PackedStringArray(["RRR", "R"]))
	assert_eq(counter.edited, 0)
	await _draw_frame()


func test_painting_over_an_unknown_character() -> void:
	var hole := _hole("Typo", ["RQR"])
	var view := _view(hole)
	view.paint_type = TileKind.Type.GREEN
	_press(view, Vector2i(1, 0))
	assert_eq(hole.rows, PackedStringArray(["RGR"]))
	assert_eq(view.cell_type(Vector2i(1, 0)), TileKind.Type.GREEN)


func test_painting_with_the_type_a_cell_already_has() -> void:
	var hole := _hole("Hole", ["RFR"])
	var view := _view(hole)
	var counter := Counter.new(view, hole)
	view.paint_type = TileKind.Type.FAIRWAY
	_press(view, Vector2i(1, 0))
	_press(view, Vector2i(1, 0), false)
	assert_eq(hole.rows, PackedStringArray(["RFR"]))
	assert_eq(counter.changed, 0, "rows not assigned")
	assert_eq(counter.edited, 0, "not edited")


func test_every_tile_type_can_be_painted() -> void:
	var hole := _hole("Hole", ["R"])
	var view := _view(hole)
	for type: TileKind.Type in TileKind.NAMES:
		view.paint_type = type
		_press(view, Vector2i(0, 0))
		_press(view, Vector2i(0, 0), false)
		assert_eq(view.cell_type(Vector2i(0, 0)), type, TileKind.NAMES[type])


func test_stroke_leaving_and_reentering_the_grid() -> void:
	var hole := _hole("Hole", ["RRR", "RRR", "RRR"])
	var view := _view(hole)
	view.paint_type = TileKind.Type.BUNKER
	_press(view, Vector2i(0, 0))
	# Out past the top-left corner, through (-1, -1), and back in with the button still held.
	_move(view, Vector2i(-1, -1))
	assert_eq(hole.rows, PackedStringArray(["BRR", "RRR", "RRR"]), "nothing painted off the grid")
	_move(view, Vector2i(1, 1))
	_move(view, Vector2i(2, 1))
	assert_eq(hole.rows, PackedStringArray(["BRR", "RBB", "RRR"]), "painting goes on back on the grid")
	# Out past the right edge and back in further down: the line between is painted where it crosses the grid.
	_move(view, Vector2i(4, 1))
	_move(view, Vector2i(2, 2))
	assert_eq(hole.rows, PackedStringArray(["BRR", "RBB", "RRB"]), "re-entered from the right")
	_press(view, Vector2i(2, 2), false)


# One step per stroke ("Undoing and redoing edits"): the view reports each finished stroke once.

## Records the view's `stroke_finished` signals as [hole, before, after].
class Strokes:
	var seen: Array[Array] = []

	func _init(view: Control) -> void:
		view.stroke_finished.connect(
				func(hole: HoleData, before: PackedStringArray, after: PackedStringArray) -> void:
					seen.append([hole, before, after]))


func test_stroke_reported_once_on_release() -> void:
	var hole := _hole("Hole", ["RRR", "RRR"])
	var view := _view(hole)
	var strokes := Strokes.new(view)
	view.paint_type = TileKind.Type.BUNKER
	_press(view, Vector2i(0, 0))
	_move(view, Vector2i(2, 0))
	assert_eq(strokes.seen.size(), 0, "not while the button is held")
	_press(view, Vector2i(2, 0), false)
	assert_eq(strokes.seen.size(), 1, "once, on release")
	if strokes.seen.size() == 1:
		assert_true(strokes.seen[0][0] == hole, "the painted hole")
		assert_eq(strokes.seen[0][1], PackedStringArray(["RRR", "RRR"]), "rows before")
		assert_eq(strokes.seen[0][2], PackedStringArray(["BBB", "RRR"]), "rows after")
	_press(view, Vector2i(2, 0), false)
	_move(view, Vector2i(1, 1))
	assert_eq(strokes.seen.size(), 1, "not again after the stroke ended")


func test_stroke_reported_on_motion_without_the_button() -> void:
	var hole := _hole("Hole", ["RRR", "RRR"])
	var view := _view(hole)
	var strokes := Strokes.new(view)
	view.paint_type = TileKind.Type.WATER
	_press(view, Vector2i(0, 1))
	_move(view, Vector2i(1, 1))
	_move(view, Vector2i(2, 1), false)
	assert_eq(strokes.seen.size(), 1, "released outside the view")
	if strokes.seen.size() == 1:
		assert_eq(strokes.seen[0][1], PackedStringArray(["RRR", "RRR"]), "rows before")
		assert_eq(strokes.seen[0][2], PackedStringArray(["RRR", "WWR"]), "rows after")


func test_stroke_reported_when_another_hole_is_shown() -> void:
	var first := _hole("First", ["RRR"])
	var second := _hole("Second", ["RRR"])
	var view := _view(first)
	var strokes := Strokes.new(view)
	view.paint_type = TileKind.Type.GREEN
	_press(view, Vector2i(0, 0))
	_move(view, Vector2i(1, 0))
	view.hole = second
	assert_eq(strokes.seen.size(), 1, "the stroke ends with the change of hole")
	if strokes.seen.size() == 1:
		assert_true(strokes.seen[0][0] == first, "for the hole that was painted")
		assert_eq(strokes.seen[0][2], PackedStringArray(["GGR"]), "rows after")
	_move(view, Vector2i(2, 0))
	_press(view, Vector2i(2, 0), false)
	assert_eq(second.rows, PackedStringArray(["RRR"]), "the new hole is not painted")
	assert_eq(strokes.seen.size(), 1, "no second report")


func test_stroke_reported_when_the_view_leaves_the_tree() -> void:
	var hole := _hole("Hole", ["RRR"])
	var view := _view(hole)
	var strokes := Strokes.new(view)
	view.paint_type = TileKind.Type.TREES
	_press(view, Vector2i(2, 0))
	view.get_parent().remove_child(view)
	assert_eq(strokes.seen.size(), 1, "the stroke ends when the view leaves")
	if strokes.seen.size() == 1:
		assert_eq(strokes.seen[0][2], PackedStringArray(["RRT"]), "rows after")
	_tree.root.add_child(view)


func test_stroke_that_changed_nothing_is_not_reported() -> void:
	var hole := _hole("Hole", ["FFR"])
	var view := _view(hole)
	var strokes := Strokes.new(view)
	view.paint_type = TileKind.Type.FAIRWAY
	_press(view, Vector2i(0, 0))
	_move(view, Vector2i(1, 0))
	_press(view, Vector2i(1, 0), false)
	assert_eq(hole.rows, PackedStringArray(["FFR"]))
	assert_eq(strokes.seen.size(), 0, "painted with the types the cells had")
