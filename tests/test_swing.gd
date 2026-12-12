extends "res://tests/gd_test.gd"
## Beam and power bar motion from openspec/specs/aiming-and-swing.

const SAMPLES := 200


func test_beam_starts_on_the_target_direction() -> void:
	assert_almost(Swing.beam_angle(0.7, 0.0), 0.7)


func test_beam_sweeps_both_ways_within_the_arc() -> void:
	var aim := 0.7
	var lowest := INF
	var highest := -INF
	for i in SAMPLES + 1:
		var angle := Swing.beam_angle(aim, Swing.DIRECTION_PERIOD * i / SAMPLES)
		lowest = minf(lowest, angle)
		highest = maxf(highest, angle)
	assert_almost(highest, aim + Swing.DIRECTION_AMPLITUDE, 0.001, "sweeps out to the right edge of the arc")
	assert_almost(lowest, aim - Swing.DIRECTION_AMPLITUDE, 0.001, "sweeps out to the left edge of the arc")


func test_power_goes_from_zero_to_full_reach_and_back() -> void:
	var reach := 6.0
	assert_almost(Swing.power(0.0, reach), 0.0)
	assert_almost(Swing.power(Swing.POWER_PERIOD * 0.25, reach), reach / 2.0)
	assert_almost(Swing.power(Swing.POWER_PERIOD * 0.5, reach), reach)
	assert_almost(Swing.power(Swing.POWER_PERIOD * 0.75, reach), reach / 2.0)
	assert_almost(Swing.power(Swing.POWER_PERIOD * 1.25, reach), reach / 2.0, 0.0001, "repeats")


func test_power_never_exceeds_reach() -> void:
	var reach := 6.0
	for i in SAMPLES + 1:
		var power := Swing.power(Swing.POWER_PERIOD * 2.0 * i / SAMPLES, reach)
		assert_true(power >= 0.0 and power <= reach + 0.0001, "power %f at sample %d" % [power, i])
