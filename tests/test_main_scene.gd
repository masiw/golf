extends "res://tests/gd_test.gd"
## The main scene: it loads, every hole starts, and the aiming, shot and round flow from
## openspec/specs/aiming-and-swing, shot-resolution and scoring work on a small test hole.
## The shot tests wait for the real flight and drop animations, so they await wait_until().

## Tee at (3, 5), cup at (3, 1), 4 tiles apart. Trees at (2, 3), water at (4, 3).
const TEST_ROWS: Array[String] = [
	"XXXXXXX",
	"XCGHGCX",
	"XFFFFFX",
	"XFTFWFX",
	"XFFFFFX",
	"XRFEFBX",
	"XXXXXXX",
]
const TEE := Vector2i(3, 5)
const NO_TARGET := Vector2i(-1, -1)


## The main scene playing `courses` in order, or the shipped course list when none are given.
## It plays as a release build, without the dev menu (tested in test_dev_menu.gd).
func _main(courses: Array[CourseData] = []) -> Node:
	var main: Node = load("res://main.tscn").instantiate()
	main.dev_tools = false
	if not courses.is_empty():
		var list := CourseList.new()
		list.courses = courses
		main.course_list = list
	return add_node(main)


func test_version_is_shown() -> void:
	var version := str(ProjectSettings.get_setting("application/config/version"))
	assert_eq(_main().version_label.text, "v" + version)


## A course named `course_name` of `hole_count` copies of the test hole, all par 4.
func _course(hole_count := 1, course_name := "Test course") -> CourseData:
	var course := CourseData.new()
	course.course_name = course_name
	for i in hole_count:
		var hole := HoleData.new()
		hole.hole_name = "Test %d" % (i + 1)
		hole.par = 4
		hole.rows = PackedStringArray(TEST_ROWS)
		course.holes.append(hole)
	return course


## Hits a shot exactly at `target`: the direction is locked before the beam moves and the power bar
## is set to the exact distance. Returns with the ball in flight.
func _shoot(main: Node, target: Vector2i) -> void:
	main._on_tile_tapped(target)
	main._on_swing_pressed()
	main._on_swing_pressed()
	main.course.power = ShotRules.distance(main.ball_cell, target)
	main._on_swing_pressed()


func _wait_for_state(main: Node, state: int) -> bool:
	return await wait_until(func() -> bool: return main.state == state)


## Taps a target and presses Swing three times, leaving the ball in flight.
func _hit(main: Node, target: Vector2i) -> void:
	main._on_tile_tapped(target)
	main._on_swing_pressed()
	main._on_swing_pressed()
	main._on_swing_pressed()


# --- Smoke ---------------------------------------------------------------------

func test_round_starts_on_first_tee() -> void:
	var main := _main()
	assert_eq(main.hole_index, 0)
	assert_eq(main.state, main.State.AIM)
	assert_eq(main.ball_cell, main.hole.find_tile(TileKind.Type.TEE))
	assert_eq(main.strokes, 0)


func test_every_hole_starts() -> void:
	var main := _main()
	for c in main.course_list.courses.size():
		var course: CourseData = main.course_list.courses[c]
		for i in course.holes.size():
			main._start_round(c, i + 1)
			var where := "%s hole %d" % [course.course_name, i + 1]
			assert_eq(main.hole, course.holes[i], where)
			assert_eq(main.state, main.State.AIM, where)
			assert_true(main.course.tile_size > 0.0, where + " tile size")


func test_game_starts_on_the_first_course() -> void:
	var main := _main()
	assert_eq(main.course_index, 0)
	assert_eq(main.course_data, main.course_list.courses[0])
	assert_eq(main.hole_index, 0)
	assert_true(main.scores.is_empty(), "empty scorecard")


# --- Aiming --------------------------------------------------------------------

func test_suggested_club_is_the_shortest_that_reaches_the_cup() -> void:
	var main := _main([_course()])
	assert_eq(main.club, Clubs.Id.IRON)


func test_tapping_a_tile_in_reach_sets_the_target() -> void:
	var main := _main([_course()])
	main._on_tile_tapped(Vector2i(3, 2))
	assert_eq(main.target_cell, Vector2i(3, 2))
	assert_eq(main.message_label.text, "Press Swing.")


func test_tapping_out_of_reach_keeps_the_target() -> void:
	var main := _main([_course()])
	main._on_club_pressed(Clubs.Id.WEDGE)
	main._on_tile_tapped(Vector2i(3, 1))  # 4 tiles; the wedge reaches 3.5 from the tee
	assert_eq(main.target_cell, NO_TARGET)
	assert_eq(main.message_label.text, "Out of range for the Wedge.")


func test_tapping_trees_keeps_the_target() -> void:
	var main := _main([_course()])
	main._on_tile_tapped(Vector2i(3, 2))
	main._on_tile_tapped(Vector2i(2, 3))
	assert_eq(main.target_cell, Vector2i(3, 2))
	assert_eq(main.message_label.text, "You can't aim into the trees.")


func test_tapping_the_ball_does_nothing() -> void:
	var main := _main([_course()])
	main._on_tile_tapped(TEE)
	assert_eq(main.target_cell, NO_TARGET)
	assert_eq(main.message_label.text, main.AIM_HINT)


func test_hazard_can_be_the_target() -> void:
	var main := _main([_course()])
	main._on_tile_tapped(Vector2i(4, 3))
	assert_eq(main.target_cell, Vector2i(4, 3))


func test_switching_to_a_shorter_club_clears_an_out_of_reach_target() -> void:
	var main := _main([_course()])
	main._on_tile_tapped(Vector2i(3, 1))  # 4 tiles; the iron reaches 6
	main._on_club_pressed(Clubs.Id.WEDGE)
	assert_eq(main.club, Clubs.Id.WEDGE)
	assert_eq(main.target_cell, NO_TARGET)
	assert_eq(main.message_label.text, main.AIM_HINT)


func test_clubs_not_usable_from_the_lie_are_disabled() -> void:
	var main := _main([_course()])
	assert_true(main.club_buttons[Clubs.Id.PUTTER].disabled, "putter on the tee")
	assert_false(main.club_buttons[Clubs.Id.DRIVER].disabled, "driver on the tee")


func test_swing_needs_a_target() -> void:
	var main := _main([_course()])
	main._on_swing_pressed()
	assert_eq(main.state, main.State.AIM)
	assert_eq(main.message_label.text, main.AIM_HINT)


# --- Swing ---------------------------------------------------------------------

func test_direction_locks_where_the_beam_is() -> void:
	var main := _main([_course()])
	main._on_tile_tapped(Vector2i(3, 2))
	main._on_swing_pressed()
	assert_eq(main.state, main.State.SWING_DIRECTION)
	main._process(0.2)
	var beam: float = main.course.beam_angle
	assert_true(absf(beam - main.aim_angle) > 0.01, "the beam has moved off the target direction")
	main._on_swing_pressed()
	assert_eq(main.state, main.State.SWING_POWER)
	assert_almost(main.shot_angle, beam)


func test_power_sets_the_shot_distance_and_takes_the_shot() -> void:
	var main := _main([_course()])
	main._on_tile_tapped(Vector2i(3, 2))
	main._on_swing_pressed()
	main._on_swing_pressed()
	main._process(0.35)
	var power: float = main.course.power
	assert_almost(power, Swing.power(0.35, Clubs.max_range(main.club, TileKind.Type.TEE)))
	main._on_swing_pressed()
	assert_almost(main.shot_power, power)
	assert_eq(main.state, main.State.FLIGHT)
	assert_eq(main.strokes, 1, "the shot counts a stroke")


func test_no_input_during_flight() -> void:
	var main := _main([_course()])
	_hit(main, Vector2i(3, 2))
	assert_eq(main.state, main.State.FLIGHT)
	main._on_tile_tapped(Vector2i(4, 4))
	main._on_club_pressed(Clubs.Id.DRIVER)
	main._on_swing_pressed()
	assert_eq(main.target_cell, Vector2i(3, 2), "target")
	assert_eq(main.club, Clubs.Id.IRON, "club")
	assert_eq(main.state, main.State.FLIGHT, "state")
	assert_true(main.swing_button.disabled, "swing button")
	for button: Button in main.club_buttons:
		assert_true(button.disabled, button.text + " button")


# --- Shots (real flight and drop animations) ----------------------------------

func test_shot_lands_and_play_continues_from_there() -> void:
	var main := _main([_course()])
	_shoot(main, Vector2i(3, 2))
	assert_eq(main.state, main.State.FLIGHT)
	assert_true(await _wait_for_state(main, main.State.AIM), "the ball lands and aiming starts again")
	assert_eq(main.ball_cell, Vector2i(3, 2))
	assert_eq(main.strokes, 1)
	assert_eq(main.message_label.text, main.AIM_HINT)


func test_shot_into_trees_stops_before_them() -> void:
	var main := _main([_course()])
	_shoot(main, Vector2i(1, 1))  # the line reaches the trees at (2, 3) after crossing (3, 4) and (2, 4)
	assert_true(await _wait_for_state(main, main.State.AIM), "the ball lands")
	assert_eq(main.ball_cell, Vector2i(2, 4))
	assert_eq(main.strokes, 1)
	assert_eq(main.message_label.text, "Blocked by the trees!")


func test_shot_into_water_is_dropped_on_the_last_dry_tile() -> void:
	var main := _main([_course()])
	_shoot(main, Vector2i(4, 3))  # crosses (3, 4) and (4, 4), lands in the water at (4, 3)
	assert_true(await wait_until(func() -> bool: return main.strokes == 2), "penalty stroke on landing")
	assert_true(main.message_label.text.begins_with("Splash!"), main.message_label.text)
	assert_true(await _wait_for_state(main, main.State.AIM), "the ball is dropped")
	assert_eq(main.ball_cell, Vector2i(4, 4))
	assert_eq(main.strokes, 2)


func test_shot_out_of_bounds_is_replayed_from_the_tee() -> void:
	var main := _main([_course()])
	_shoot(main, Vector2i(3, 6))
	assert_true(await _wait_for_state(main, main.State.AIM), "the ball is replayed")
	assert_eq(main.ball_cell, TEE)
	assert_eq(main.strokes, 2)
	assert_true(main.message_label.text.begins_with("Out of bounds!"), main.message_label.text)


func test_shot_into_the_cup_finishes_the_hole() -> void:
	var main := _main([_course()])
	_shoot(main, Vector2i(3, 1))
	assert_true(await _wait_for_state(main, main.State.DONE), "the hole is finished")
	assert_eq(main.ball_cell, Vector2i(3, 1))
	assert_eq(main.scores, [1] as Array[int])
	assert_true(main.result_panel.visible, "result shown")
	assert_true(main.result_label.text.begins_with("Hole in one!"), main.result_label.text)


# --- Round ---------------------------------------------------------------------

func test_finishing_a_hole_shows_the_result() -> void:
	var main := _main([_course(2)])
	main.strokes = 3
	main._finish_hole()
	assert_eq(main.state, main.State.DONE)
	assert_true(main.result_panel.visible)
	assert_eq(main.result_label.text, "Birdie!\n3 strokes (par 4)\nRound: -1")
	assert_eq(main.play_again_button.text, "Next hole")


func test_next_hole_starts_fresh_and_keeps_the_round_score() -> void:
	var main := _main([_course(2)])
	main.strokes = 3
	main._finish_hole()
	main._on_result_button_pressed()
	assert_eq(main.hole_index, 1)
	assert_eq(main.strokes, 0)
	assert_eq(main.ball_cell, TEE)
	assert_eq(main.state, main.State.AIM)
	assert_false(main.result_panel.visible)
	assert_true(main.lie_label.text.contains("Round -1"), main.lie_label.text)


func test_last_hole_leads_to_final_score_and_play_again() -> void:
	var main := _main([_course(2)])
	main.strokes = 5
	main._finish_hole()
	main._on_result_button_pressed()
	main.strokes = 4
	main._finish_hole()
	assert_eq(main.play_again_button.text, "Final score")
	main._on_result_button_pressed()
	assert_eq(main.result_label.text, "Test course complete\n9 strokes (+1)")
	assert_eq(main.play_again_button.text, "Play again", "only one course")
	main._on_result_button_pressed()
	assert_eq(main.course_index, 0)
	assert_eq(main.hole_index, 0)
	assert_true(main.scores.is_empty(), "scores cleared")
	assert_eq(main.strokes, 0)
	assert_false(main.result_panel.visible)


## Finishes every hole of the current course with `strokes` each and presses "Final score".
func _finish_course(main: Node, strokes := 4) -> void:
	for i in main.course_data.holes.size():
		main.strokes = strokes
		main._finish_hole()
		main._on_result_button_pressed()


func test_final_score_of_a_nine_hole_course() -> void:
	var main := _main([_course(9, "Short")])
	_finish_course(main, 5)
	assert_true(main.round_over, "final score shown")
	assert_eq(main.result_label.text, "Short complete\n45 strokes (+9)")


func test_final_score_of_an_eighteen_hole_course() -> void:
	var main := _main([_course(18, "Long")])
	for i in 18:
		main.strokes = 3 if i < 9 else 5
		main._finish_hole()
		main._on_result_button_pressed()
	assert_eq(main.result_label.text, "Long complete\n72 strokes (E)\nOut 27   In 45")


func test_next_course_starts_on_hole_1_with_an_empty_scorecard() -> void:
	var main := _main([_course(2, "First"), _course(3, "Second")])
	_finish_course(main)
	assert_eq(main.play_again_button.text, "Next course")
	main._on_result_button_pressed()
	assert_eq(main.course_index, 1)
	assert_eq(main.course_data.course_name, "Second")
	assert_eq(main.hole_index, 0)
	assert_true(main.scores.is_empty(), "scores cleared")
	assert_eq(main.strokes, 0)
	assert_eq(main.ball_cell, TEE)
	assert_eq(main.state, main.State.AIM)
	assert_false(main.round_over, "round not over")
	assert_false(main.result_panel.visible)


func test_play_again_after_the_last_course_starts_the_first() -> void:
	var main := _main([_course(2, "First"), _course(3, "Second")])
	_finish_course(main)
	main._on_result_button_pressed()
	_finish_course(main)
	assert_true(main.result_label.text.begins_with("Second complete"), main.result_label.text)
	assert_eq(main.play_again_button.text, "Play again")
	main._on_result_button_pressed()
	assert_eq(main.course_index, 0)
	assert_eq(main.course_data.course_name, "First")
	assert_eq(main.hole_index, 0)
	assert_true(main.scores.is_empty(), "scores cleared")
	assert_false(main.result_panel.visible)


func test_development_settings_apply_to_the_first_round_only() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	var list := CourseList.new()
	list.courses = [_course(2, "First"), _course(3, "Second")] as Array[CourseData]
	main.course_list = list
	main.start_course = 2
	main.start_hole = 3
	main.dev_tools = false
	add_node(main)
	assert_eq(main.course_index, 1)
	assert_eq(main.hole_index, 2)
	main.strokes = 4
	main._finish_hole()
	main._on_result_button_pressed()  # final score
	main._on_result_button_pressed()  # play again
	assert_eq(main.course_index, 0)
	assert_eq(main.hole_index, 0)
