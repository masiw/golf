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
