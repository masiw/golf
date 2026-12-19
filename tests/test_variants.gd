extends "res://tests/gd_test.gd"
## The swing variants for the developer (#106): at the defaults they play exactly as the rules, then each on its own.

## Ball on the tee at (0, 1); cup at (6, 1), water at (9, 1), trees at (7, 2).
const ROWS: Array[String] = ["GGGGGGGGGG", "EFFFFFHGGW", "FFFFFFFTFF"]
const TEE := Vector2(0.5, 1.5)


func _hole() -> HoleData:
	var hole := HoleData.new()
	hole.par = 3
	hole.rows = PackedStringArray(ROWS)
	return hole


func test_defaults_play_like_the_rules_on_every_hole() -> void:
	var variants := Variants.new()
	assert_true(variants.is_default())
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var list: CourseList = load("res://courses/course_list.tres")
	for course in list.courses:
		for hole in course.holes:
			for i in 200:
				var cell := Vector2i(rng.randi() % hole.width(), rng.randi() % hole.height())
				if not TileKind.is_playable(hole.get_tile(cell)):
					continue
				var angle := rng.randf() * TAU
				var power := rng.randf() * 9.0
				var real := ShotRules.resolve(hole, cell, angle, power)
				var at := variants.ball_point(cell, Vector2(cell) + Vector2(0.2, 0.7))
				var shot := variants.resolve(hole, at, angle, power, Clubs.Id.DRIVER)
				var target := Vector2i(rng.randi() % hole.width(), rng.randi() % hole.height())
				if [real.end, real.path, real.landing, real.next_cell, real.outcome, real.penalty, real.hit_trees] \
						!= [shot.end, shot.path, shot.landing, shot.next_cell, shot.outcome, shot.penalty, shot.hit_trees] \
						or variants.check_target(hole, cell, at, target, 6.0) != ShotRules.check_target(hole, cell, target, 6.0):
					fail("%s: %s angle %f power %f differs" % [hole.hole_name, cell, angle, power])
					return
	for club: Clubs.Id in Clubs.Id.values():
		assert_eq(variants.swing_speed(club), 1.0, Clubs.NAMES[club])
	assert_eq(variants.summary(), "none")


func test_at_the_defaults_the_ball_rests_on_its_tiles_centre() -> void:
	var shot := Variants.new().resolve(_hole(), TEE, 0.0, 3.2, Clubs.Id.WOOD)
	assert_eq(shot.landing, Vector2i(3, 1))
	assert_eq(shot.rest, Vector2(3.5, 1.5))
	assert_eq(shot.carry_end, shot.rest)


func test_small_cup_needs_a_closer_ball() -> void:
	var variants := Variants.new()
	variants.cup = 2
	assert_eq(variants.resolve(_hole(), TEE, 0.0, 6.1, Clubs.Id.WOOD).outcome, ShotRules.Outcome.HOLED)
	var miss := variants.resolve(_hole(), TEE, 0.0, 6.4, Clubs.Id.WOOD)
	assert_eq(miss.outcome, ShotRules.Outcome.REST)
	assert_eq(miss.landing, Vector2i(6, 1))
	assert_almost(miss.rest.x, 6.9)
	assert_eq(variants.ball_point(miss.landing, miss.rest), miss.rest, "the ball keeps its exact position")


func test_next_to_a_small_cup_the_ball_lies_on_green_and_can_aim_at_the_cup() -> void:
	var variants := Variants.new()
	var hole := _hole()
	var cup := Vector2i(6, 1)
	assert_eq(variants.check_target(hole, cup, Vector2(6.9, 1.5), cup, 3.0), ShotRules.Target.BALL_TILE,
			"at the defaults the ball is never on the cup tile")
	variants.cup = 1
	assert_eq(variants.lie(hole, cup), TileKind.Type.GREEN)
	assert_eq(variants.check_target(hole, cup, Vector2(6.9, 1.5), cup, 3.0), ShotRules.Target.OK)
	assert_eq(variants.check_target(hole, Vector2i(3, 1), Vector2(3.5, 1.5), Vector2i(3, 1), 3.0), ShotRules.Target.BALL_TILE)
	assert_almost(variants.distance(Vector2(6.9, 1.5), cup), 0.4)


func test_roll_runs_on_and_stops_at_hazards() -> void:
	var variants := Variants.new()
	variants.cup = 2
	variants.roll = 2
	var run := variants.resolve(_hole(), TEE, 0.0, 4.0, Clubs.Id.DRIVER)
	assert_almost(run.carry_end.x, 4.5)
	assert_almost(run.rest.x, 4.5 + 4.0 * 0.3)
	assert_eq(variants.resolve(_hole(), TEE, 0.0, 8.0, Clubs.Id.DRIVER).outcome, ShotRules.Outcome.WATER,
			"rolls into the water and stops there")
	var trees := variants.resolve(_hole(), Vector2(0.5, 2.5), 0.0, 6.0, Clubs.Id.DRIVER)
	assert_eq(trees.landing, Vector2i(6, 2), "rolls up to the trees")
	assert_true(trees.hit_trees)
	assert_eq(trees.path.back(), Vector2i(7, 2), "the path ends with the trees, as in the rules")
	assert_eq(variants.resolve(_hole(), TEE, 0.0, 3.0, Clubs.Id.PUTTER).rest, TEE + Vector2(3.0, 0.0),
			"a putt does not roll on")


func test_rough_holds_the_roll_back() -> void:
	var variants := Variants.new()
	variants.cup = 2
	variants.roll = 2
	var hole := HoleData.new()
	hole.rows = PackedStringArray(["EFFFRRRRRR"])
	var on_rough := variants.resolve(hole, Vector2(0.5, 0.5), 0.0, 4.0, Clubs.Id.DRIVER)
	assert_almost(on_rough.rest.x - on_rough.carry_end.x, 4.0 * 0.3 * 0.4)


func test_roll_with_the_whole_tile_cup_rests_on_a_tile_centre() -> void:
	var variants := Variants.new()
	variants.roll = 1
	var shot := variants.resolve(_hole(), TEE, 0.0, 2.0, Clubs.Id.DRIVER)
	assert_almost(shot.carry_end.x, 2.5)
	assert_eq(shot.landing, Vector2i(2, 1))
	assert_eq(shot.rest, Vector2(2.5, 1.5))
	var onto_cup := variants.resolve(_hole(), TEE, 0.0, 5.0, Clubs.Id.DRIVER)
	assert_eq(Vector2i(onto_cup.carry_end.floor()), Vector2i(5, 1), "comes down before the cup")
	assert_eq(onto_cup.outcome, ShotRules.Outcome.HOLED, "rolls onto the cup tile")
	variants.roll = 2
	var on_cup := variants.resolve(_hole(), TEE, 0.0, 5.8, Clubs.Id.DRIVER)
	assert_eq(on_cup.outcome, ShotRules.Outcome.HOLED, "comes down on the cup tile, which a long roll would leave")
	assert_eq(on_cup.rest, Vector2(6.5, 1.5))


func test_longer_clubs_swing_faster() -> void:
	var variants := Variants.new()
	for speed in range(1, Variants.CLUB_SPEED.size()):
		variants.speed = speed
		for club in range(1, Clubs.Id.size()):
			assert_true(variants.swing_speed(club - 1) > variants.swing_speed(club), Clubs.NAMES[club])
	assert_eq(variants.summary(), "clubs much faster")


func test_scatter_moves_the_ball_and_repeats_with_the_same_seed() -> void:
	var variants := Variants.new()
	variants.scatter = 2
	var ends: Array[Vector2] = []
	for i in 2:
		variants.rng.seed = 3
		ends.append(variants.resolve(_hole(), TEE, 0.0, 5.0, Clubs.Id.IRON).end)
	assert_eq(ends[0], ends[1])
	assert_ne(ends[0], TEE + Vector2(5.0, 0.0))


func test_every_table_has_a_name_per_option_and_a_value_per_club() -> void:
	assert_eq(Variants.CUP_NAMES.size(), Variants.CUP_RADIUS.size())
	assert_eq(Variants.SPEED_NAMES.size(), Variants.CLUB_SPEED.size())
	assert_eq(Variants.ROLL_NAMES.size(), Variants.ROLL.size())
	assert_eq(Variants.SCATTER_NAMES.size(), Variants.SCATTER.size())
	for row: Array in Variants.CLUB_SPEED + Variants.ROLL:
		assert_eq(row.size(), Clubs.Id.size())
