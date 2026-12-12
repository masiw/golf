extends "res://tests/gd_test.gd"
## Smoke tests: the main scene loads and every hole can be started without errors.


func _main() -> Node:
	return add_node(load("res://main.tscn").instantiate())


func test_round_starts_on_first_tee() -> void:
	var main := _main()
	assert_eq(main.hole_index, 0)
	assert_eq(main.state, main.State.AIM)
	assert_eq(main.ball_cell, main.hole.find_tile(TileKind.Type.TEE))
	assert_eq(main.strokes, 0)


func test_every_hole_starts() -> void:
	var main := _main()
	for i in main.course_data.holes.size():
		main.hole_index = i
		main._start_hole()
		assert_eq(main.state, main.State.AIM, "hole %d" % (i + 1))
		assert_true(main.course.tile_size > 0.0, "hole %d tile size" % (i + 1))
