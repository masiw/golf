extends "res://tests/gd_test.gd"
## The dev menu (#106): only in debug builds, and what it does to the round.


func _main(dev_tools := true) -> Node:
	var main: Node = load("res://main.tscn").instantiate()
	main.dev_tools = dev_tools
	return add_node(main)


func _buttons(main: Node) -> Array[Node]:
	return main.dev_menu.panel.find_children("*", "Button", true, false)


func _button(main: Node, text: String) -> Button:
	for button: Button in _buttons(main):
		if button.text.begins_with(text):
			return button
	fail("no button " + text)
	return null


func test_release_builds_have_no_dev_menu() -> void:
	var main := _main(false)
	assert_eq(main.dev_menu, null)
	assert_eq(main.find_children("*", "DevMenu", true, false).size(), 0)
	assert_eq(main.course_list.courses.size(), 2, "no stretched course")
	assert_true(main.variants.is_default())


func test_debug_builds_offer_it() -> void:
	var fresh: Node = load("res://main.tscn").instantiate()
	assert_eq(fresh.dev_tools, OS.is_debug_build())
	fresh.free()
	var main := _main()
	assert_false(main.dev_menu.panel.visible)
	main.dev_menu.open_button.pressed.emit()
	assert_true(main.dev_menu.panel.visible)
	assert_eq(main.dev_menu.open_button.text, "Dev  ·  variants: none")


func test_a_variant_row_changes_the_option() -> void:
	var main := _main()
	_button(main, "Cup:").pressed.emit()
	assert_eq(main.variants.cup, 1)
	assert_eq(main.course.cup_radius, Variants.CUP_RADIUS[1], "the cup is drawn at its size")
	assert_true("cup medium" in main.dev_menu.open_button.text, main.dev_menu.open_button.text)
	_button(main, "Roll:").pressed.emit()
	_button(main, "Roll:").pressed.emit()
	assert_eq(main.variants.roll, 2)
	assert_eq(_button(main, "Roll:").text, "Roll: long")


func test_next_and_previous_hole() -> void:
	var main := _main()
	_button(main, "Next hole").pressed.emit()
	assert_false(main.dev_menu.panel.visible, "choosing closes the menu")
	assert_eq(main.hole_index, 1)
	assert_eq(main.scores, [main.course_data.holes[0].par] as Array[int], "the skipped hole counts as par")
	_button(main, "Previous hole").pressed.emit()
	assert_eq(main.hole_index, 0)
	assert_eq(main.scores.size(), 0)


func test_replay_and_previous_hole_from_the_final_score() -> void:
	var main := _main()
	var last: int = main.course_data.holes.size()
	main._start_round(0, last)
	main.strokes = 3
	main._finish_hole()
	main._on_result_button_pressed()
	assert_true(main.round_over)
	_button(main, "Next hole").pressed.emit()
	assert_true(main.round_over, "no next hole after the last")
	_button(main, "Replay this hole").pressed.emit()
	assert_false(main.round_over)
	assert_eq(main.hole_index, last - 1)
	assert_eq(main.scores.size(), last - 1, "the replayed hole's score is forgotten")
	assert_false(main.result_panel.visible)
	main.strokes = 3
	main._finish_hole()
	main._on_result_button_pressed()
	_button(main, "Previous hole").pressed.emit()
	assert_eq(main.hole_index, last - 2)
	assert_eq(main.scores.size(), last - 2)


func test_back_to_the_whole_tile_cup_moves_the_ball_to_its_tiles_centre() -> void:
	var main := _main()
	main.variants.cup = 2
	var cell: Vector2i = main.ball_cell + Vector2i(0, -2)
	main._place_ball(cell, ShotRules.cell_center(cell) + Vector2(0.3, 0.2))
	main._enter_aim("")
	main._on_tile_tapped(cell + Vector2i(0, -1))
	_button(main, "Cup:").pressed.emit()  # From the smallest cup round to the whole tile.
	assert_eq(main.variants.cup, 0)
	assert_eq(main.ball_at, ShotRules.cell_center(cell))
	assert_eq(main.course.ball_pos, main.ball_at)
	assert_eq(main.target_cell, Vector2i(-1, -1), "aiming starts again")


func test_changing_a_variant_during_the_swing_starts_aiming_again() -> void:
	var main := _main()
	main.variants.cup = 2
	var cell: Vector2i = main.ball_cell + Vector2i(0, -2)
	main._place_ball(cell, ShotRules.cell_center(cell) + Vector2(0.3, 0.2))
	main._enter_aim("")
	main._on_tile_tapped(cell + Vector2i(0, -1))
	main._on_swing_pressed()
	main._on_swing_pressed()
	assert_eq(main.state, main.State.SWING_POWER)
	_button(main, "Cup:").pressed.emit()
	assert_eq(main.state, main.State.AIM)
	assert_eq(main.ball_at, ShotRules.cell_center(cell))
	assert_false(main.course.beam_visible)


func test_back_to_the_whole_tile_cup_next_to_the_cup_finishes_the_hole() -> void:
	var main := _main()
	main.variants.cup = 2
	var cup: Vector2i = main.hole.find_tile(TileKind.Type.HOLE)
	main._place_ball(cup, ShotRules.cell_center(cup) + Vector2(0.4, 0))
	main.strokes = 2
	main._enter_aim("")
	_button(main, "Cup:").pressed.emit()  # From the smallest cup round to the whole tile.
	assert_eq(main.state, main.State.DONE)
	assert_eq(main.scores, [2] as Array[int])


func test_every_button_can_be_reached_with_many_courses() -> void:
	var main := _main()
	var list := CourseList.new()
	for i in 8:
		list.courses.append(main.course_list.courses[0])
	main.dev_menu.set_courses(list)
	main.dev_menu.toggle()
	await wait_until(func() -> bool: return false, 0.1)
	var scroll: ScrollContainer = main.dev_menu.panel.find_children("*", "ScrollContainer", true, false)[0]
	var close := _button(main, "Close")
	scroll.ensure_control_visible(close)
	await wait_until(func() -> bool: return false, 0.1)
	assert_true(scroll.get_global_rect().encloses(close.get_global_rect()), "Close scrolls into view")


func test_final_score_lists_each_holes_strokes_and_the_holes_in_one() -> void:
	var main := _main()
	var holes: Array[HoleData] = main.course_data.holes
	var played: Array[int] = []
	for i in holes.size():
		if i == 2:
			_button(main, "Next hole").pressed.emit()  # Skipped: counts as par.
			played.append(holes[i].par)
			continue
		main.strokes = 1 if i % 4 == 0 else 4
		if i == 5:
			main._finish_hole()
			_button(main, "Replay this hole").pressed.emit()  # The replay's score replaces the first.
			main.strokes = 1
		main._finish_hole()
		played.append(main.strokes)
		main._on_result_button_pressed()
	assert_true(main.round_over)
	var each: PackedStringArray = []
	for strokes in played:
		each.append(str(strokes))
	assert_eq(main.scores, played)
	assert_eq(main.message_label.text, "%s\nHoles in one: %d" % ["  ".join(each), played.count(1)])
	assert_true(played.count(1) >= 2, "the test has holes in one to count")


func test_release_builds_show_no_scorecard_line() -> void:
	var main := _main(false)
	for i in main.course_data.holes.size():
		main.strokes = 1
		main._finish_hole()
		main._on_result_button_pressed()
	assert_true(main.round_over)
	assert_eq(main.message_label.text, "")


func test_replay_rescues_a_stuck_hole() -> void:
	var main := _main()
	main.strokes = 2
	main.state = main.State.FLIGHT
	main.dev_menu.toggle()
	assert_true(main.dev_menu.panel.visible, "opens in any state")
	_button(main, "Replay this hole").pressed.emit()
	assert_eq(main.state, main.State.AIM)
	assert_eq(main.strokes, 0)


func test_restart_on_the_stretched_course() -> void:
	var main := _main()
	assert_eq(main.course_list.courses.size(), 3)
	_button(main, "Restart on Stretched (test)").pressed.emit()
	assert_eq(main.course_index, 2)
	assert_eq(main.hole_index, 0)
	assert_true(main.hole.hole_name.ends_with("(long)"), main.hole.hole_name)


func test_stretched_holes_are_a_third_longer_and_valid() -> void:
	var list: CourseList = load("res://courses/course_list.tres")
	var longer := Variants.with_stretched_course(list)
	assert_eq(longer.courses.size(), list.courses.size() + 1)
	assert_eq(list.courses.size(), 2, "the course list itself is unchanged")
	for course in list.courses:
		for hole in course.holes:
			var long := Variants.stretch(hole)
			assert_eq(HoleCheck.problems(long), [] as Array[String], long.hole_name)
			assert_eq(long.height(), hole.height() + ceili(hole.height() / 3.0), long.hole_name)
			assert_eq(long.par, hole.par)
			assert_eq(long.find_tile(TileKind.Type.HOLE).x, hole.find_tile(TileKind.Type.HOLE).x, long.hole_name)


func test_a_hole_with_no_plain_rows_still_gets_longer() -> void:
	var hole := HoleData.new()
	hole.hole_name = "Tiny"
	hole.par = 3
	hole.rows = PackedStringArray(["EF", "GH"])
	var long := Variants.stretch(hole)
	assert_eq(long.rows, PackedStringArray(["EF", "EF", "GH"]))
	assert_eq(HoleCheck.problems(long), [] as Array[String])
	assert_eq(long.hole_name, "Tiny (long)")


func test_a_hole_with_the_cup_on_every_row_says_it_was_not_stretched() -> void:
	var hole := HoleData.new()
	hole.hole_name = "One row"
	hole.par = 3
	hole.rows = PackedStringArray(["EGH"])
	var same := Variants.stretch(hole)
	assert_eq(same.rows, hole.rows)
	assert_eq(same.hole_name, "One row (too short to stretch)")


func test_a_long_course_name_does_not_widen_the_menu() -> void:
	var main := _main()
	var list := CourseList.new()
	var course := CourseData.new()
	course.course_name = "A very long course name ".repeat(20)
	list.courses.append(course)
	main.dev_menu.set_courses(list)
	main.dev_menu.toggle()
	await wait_until(func() -> bool: return false, 0.1)
	var view := main.get_viewport().get_visible_rect()
	for button: Button in _buttons(main):
		assert_true(view.encloses(button.get_global_rect()), button.text.left(30))


func test_tap_in_after_missing_the_small_cup() -> void:
	var main := _main()
	main.variants.cup = 2
	var cup: Vector2i = main.hole.find_tile(TileKind.Type.HOLE)
	main._place_ball(cup, ShotRules.cell_center(cup) + Vector2(0.4, 0))
	main._enter_aim("")
	assert_eq(main.club, Clubs.Id.PUTTER)
	main._on_tile_tapped(cup)
	assert_eq(main.target_cell, cup)
	main._on_swing_pressed()
	main._on_swing_pressed()
	main.course.power = 0.4
	main._on_swing_pressed()
	assert_true(await wait_until(func() -> bool: return main.state == main.State.DONE), "holed")


## Random shots with a small cup, faster long clubs and short roll: after every shot the player can aim again.
func test_random_shots_with_variants_always_leave_a_target() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var main := _main()
	main.variants.cup = 2
	main.variants.speed = 1
	main.variants.roll = 1
	for course_index in 2:
		for hole_number in range(1, 10):
			main._start_round(course_index, hole_number)
			for shot in 12:
				if main.state == main.State.DONE:
					break
				var targets: Array[Vector2i] = []
				for y in main.hole.height():
					for x in main.hole.width():
						var cell := Vector2i(x, y)
						if main.variants.check_target(main.hole, main.ball_cell, main.ball_at, cell, main._max_range()) \
								== ShotRules.Target.OK:
							targets.append(cell)
				if targets.is_empty() or main.state != main.State.AIM:
					fail("%s: no target in state %d, ball %s, club %s" % [main.hole.hole_name, main.state,
							main.ball_at, Clubs.NAMES[main.club]])
					return
				main._on_tile_tapped(targets[rng.randi() % targets.size()])
				main._on_swing_pressed()
				main.course.beam_angle += rng.randfn(0.0, 0.15)
				main._on_swing_pressed()
				main.course.power = maxf(0.0, main.course.target_distance * (1.0 + rng.randfn(0.0, 0.2)))
				main._on_swing_pressed()
				if not await wait_until(func() -> bool: return main.state in [main.State.AIM, main.State.DONE], 10.0):
					fail("%s: stuck in state %d, ball %s" % [main.hole.hole_name, main.state, main.ball_at])
					return
