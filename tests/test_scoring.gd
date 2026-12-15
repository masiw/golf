extends "res://tests/gd_test.gd"
## openspec/specs/scoring: score names, round score and the final scorecard.


func _holes(pars: Array[int]) -> Array[HoleData]:
	var holes: Array[HoleData] = []
	for par in pars:
		var hole := HoleData.new()
		hole.par = par
		holes.append(hole)
	return holes


func test_score_names() -> void:
	var cases := [
		[2, 5, "Albatross!"],
		[3, 5, "Eagle!"],
		[3, 4, "Birdie!"],
		[4, 4, "Par"],
		[5, 4, "Bogey"],
		[6, 4, "Double bogey"],
		[7, 4, "Triple bogey"],
		[8, 4, "+4"],
	]
	for c: Array in cases:
		assert_eq(Scoring.score_name(c[0], c[1]), c[2], "%d strokes on a par %d" % [c[0], c[1]])


func test_hole_in_one_wins_over_other_names() -> void:
	for par in [3, 4, 5]:
		assert_eq(Scoring.score_name(1, par), "Hole in one!", "par %d" % par)


func test_round_to_par_counts_only_finished_holes() -> void:
	var holes := _holes([4, 3, 5])
	assert_eq(Scoring.round_to_par([5, 2] as Array[int], holes), 0)
	assert_eq(Scoring.round_to_par([6] as Array[int], holes), 2)
	assert_eq(Scoring.round_to_par([] as Array[int], holes), 0)


func test_format_to_par() -> void:
	assert_eq(Scoring.format_to_par(0), "E")
	assert_eq(Scoring.format_to_par(2), "+2")
	assert_eq(Scoring.format_to_par(-1), "-1")


func test_strokes_text() -> void:
	assert_eq(Scoring.strokes_text(1), "1 stroke")
	assert_eq(Scoring.strokes_text(3), "3 strokes")


func test_out_is_the_first_nine_holes() -> void:
	var scores: Array[int] = []
	for i in 18:
		scores.append(i + 1)  # 1, 2, ... 18
	assert_eq(Scoring.total(scores), 171)
	assert_eq(Scoring.front_nine(scores), 45)  # 1 + ... + 9


func test_out_with_fewer_than_nine_holes() -> void:
	assert_eq(Scoring.front_nine([4, 5] as Array[int]), 9)


func test_out_and_in_only_above_nine_holes() -> void:
	assert_false(Scoring.shows_out_in(9), "9 holes")
	assert_true(Scoring.shows_out_in(18), "18 holes")
	assert_false(Scoring.shows_out_in(1), "1 hole")
	assert_true(Scoring.shows_out_in(10), "10 holes")
