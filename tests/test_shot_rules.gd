extends "res://tests/gd_test.gd"
## openspec/specs/shot-resolution, plus the targeting rules from openspec/specs/aiming-and-swing.
## Most holes here are a single fairway row with the ball at (1, 1), hit east (angle 0).
## The ball starts at x = 1.5, so a shot of power p ends in column floor(1.5 + p).

const EAST := 0.0
const BALL := Vector2i(1, 1)


func _hole(middle_row: String) -> HoleData:
	var border := "X".repeat(middle_row.length())
	var hole := HoleData.new()
	hole.rows = PackedStringArray([border, middle_row, border])
	return hole


func _shoot(middle_row: String, power: float) -> ShotRules.Result:
	return ShotRules.resolve(_hole(middle_row), BALL, EAST, power)


# --- Targeting -----------------------------------------------------------------

func test_target_in_reach() -> void:
	assert_eq(ShotRules.check_target(_hole("XEFFFFX"), BALL, Vector2i(4, 1), 3.5), ShotRules.Target.OK)


func test_target_out_of_reach() -> void:
	assert_eq(ShotRules.check_target(_hole("XEFFFFX"), BALL, Vector2i(5, 1), 3.5), ShotRules.Target.OUT_OF_RANGE)


func test_target_at_exactly_full_reach() -> void:
	assert_eq(ShotRules.check_target(_hole("XEFFFFX"), BALL, Vector2i(4, 1), 3.0), ShotRules.Target.OK)


func test_target_trees() -> void:
	assert_eq(ShotRules.check_target(_hole("XEFTFFX"), BALL, Vector2i(3, 1), 9.0), ShotRules.Target.TREES)


func test_target_ball_tile() -> void:
	assert_eq(ShotRules.check_target(_hole("XEFFFFX"), BALL, BALL, 9.0), ShotRules.Target.BALL_TILE)


func test_hazards_can_be_targeted() -> void:
	var hole := _hole("XEWBFFX")
	assert_eq(ShotRules.check_target(hole, BALL, Vector2i(2, 1), 9.0), ShotRules.Target.OK, "water")
	assert_eq(ShotRules.check_target(hole, BALL, Vector2i(3, 1), 9.0), ShotRules.Target.OK, "bunker")
	assert_eq(ShotRules.check_target(hole, BALL, Vector2i(0, 1), 9.0), ShotRules.Target.OK, "out of bounds")


func test_distance_is_centre_to_centre() -> void:
	assert_almost(ShotRules.distance(Vector2i(0, 0), Vector2i(3, 4)), 5.0)


# --- Flight --------------------------------------------------------------------

func test_ball_travels_in_a_straight_line_for_the_chosen_distance() -> void:
	var shot := ShotRules.resolve(_hole("XEFFFFX"), BALL, PI / 2.0, 2.0)  # straight down
	assert_almost(shot.end.x, 1.5)
	assert_almost(shot.end.y, 3.5)
	assert_eq(shot.path, [Vector2i(1, 2), Vector2i(1, 3)] as Array[Vector2i])


func test_overhitting_goes_past_the_target() -> void:
	# The target doesn't matter once the shot is hit: only direction and power do.
	var shot := _shoot("XEFFFFX", 3.0)
	assert_eq(shot.landing, Vector2i(4, 1))
	assert_eq(shot.outcome, ShotRules.Outcome.REST)


func test_path_lists_crossed_tiles_in_order_without_the_ball_tile() -> void:
	var shot := _shoot("XEFFFFX", 3.0)
	assert_eq(shot.path, [Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1)] as Array[Vector2i])


func test_flying_over_water_has_no_effect() -> void:
	var shot := _shoot("XEWWFFX", 3.0)
	assert_eq(shot.landing, Vector2i(4, 1))
	assert_eq(shot.outcome, ShotRules.Outcome.REST)
	assert_eq(shot.penalty, 0)
	assert_false(shot.hit_trees)


# --- Trees ---------------------------------------------------------------------

func test_trees_stop_the_ball_on_the_last_tile_before_them() -> void:
	var shot := _shoot("XEFRTFX", 4.0)
	assert_true(shot.hit_trees)
	assert_eq(shot.landing, Vector2i(3, 1))
	assert_eq(shot.next_cell, Vector2i(3, 1))
	assert_eq(shot.outcome, ShotRules.Outcome.REST)


func test_trees_on_the_first_tile_keep_the_ball_in_place() -> void:
	var shot := _shoot("XETFFX", 3.0)
	assert_true(shot.hit_trees)
	assert_eq(shot.landing, BALL)
	assert_eq(shot.next_cell, BALL)
	assert_eq(shot.penalty, 0)


# --- Cup -----------------------------------------------------------------------

func test_ball_stopping_on_the_cup_is_holed() -> void:
	var shot := _shoot("XEFGHGX", 3.0)
	assert_eq(shot.landing, Vector2i(4, 1))
	assert_eq(shot.outcome, ShotRules.Outcome.HOLED)


func test_ball_flying_over_the_cup_is_not_holed() -> void:
	var shot := _shoot("XEFHGGX", 3.0)
	assert_eq(shot.landing, Vector2i(4, 1))
	assert_eq(shot.outcome, ShotRules.Outcome.REST)


# --- Water ---------------------------------------------------------------------

func test_water_drops_on_the_last_dry_tile_crossed() -> void:
	var shot := _shoot("XEFRWWX", 3.0)
	assert_eq(shot.landing, Vector2i(4, 1))
	assert_eq(shot.outcome, ShotRules.Outcome.WATER)
	assert_eq(shot.penalty, 1)
	assert_eq(shot.next_cell, Vector2i(3, 1))


func test_water_drop_skips_water_crossed_earlier() -> void:
	var shot := _shoot("XEWFWWX", 3.0)
	assert_eq(shot.next_cell, Vector2i(3, 1))


func test_water_straight_away_drops_back_at_the_ball() -> void:
	var shot := _shoot("XEWWWX", 2.0)
	assert_eq(shot.outcome, ShotRules.Outcome.WATER)
	assert_eq(shot.penalty, 1)
	assert_eq(shot.next_cell, BALL)


# --- Out of bounds -------------------------------------------------------------

func test_landing_on_out_of_bounds_tile_replays_from_the_ball() -> void:
	var shot := _shoot("XEFFXX", 3.0)
	assert_eq(shot.landing, Vector2i(4, 1))
	assert_eq(shot.outcome, ShotRules.Outcome.OUT_OF_BOUNDS)
	assert_eq(shot.penalty, 1)
	assert_eq(shot.next_cell, BALL)


func test_landing_off_the_grid_replays_from_the_ball() -> void:
	var shot := _shoot("XEFFX", 6.0)
	assert_false(_hole("XEFFX").is_inside(shot.landing))
	assert_eq(shot.outcome, ShotRules.Outcome.OUT_OF_BOUNDS)
	assert_eq(shot.penalty, 1)
	assert_eq(shot.next_cell, BALL)


func test_crossing_out_of_bounds_tiles_has_no_effect() -> void:
	var shot := _shoot("XEXXFFX", 3.0)
	assert_eq(shot.outcome, ShotRules.Outcome.REST)
	assert_eq(shot.landing, Vector2i(4, 1))


# --- Next shot -----------------------------------------------------------------

func test_next_shot_is_played_from_the_landing_tile() -> void:
	var shot := _shoot("XEFFBFX", 3.0)
	assert_eq(shot.outcome, ShotRules.Outcome.REST)
	assert_eq(shot.penalty, 0)
	assert_eq(shot.next_cell, Vector2i(4, 1))
