class_name Swing
extends RefCounted
## Motion of the two-step swing: the sweeping direction beam, then the power bar.
## `time` is seconds since the step started, already multiplied by the lie's swing speed
## (Clubs.swing_speed), so harder lies move faster.
## Behaviour is specified in openspec/specs/aiming-and-swing.

## Half-width of the beam's sweep either side of the target direction.
const DIRECTION_AMPLITUDE := deg_to_rad(18.0)
## Seconds for one full left-right-left sweep (at swing speed 1).
const DIRECTION_PERIOD := 1.6
## Seconds for the power bar to go out to full reach and back (at swing speed 1).
const POWER_PERIOD := 1.4


## Direction of the beam, in radians, sweeping back and forth around `aim_angle`.
static func beam_angle(aim_angle: float, time: float) -> float:
	return aim_angle + DIRECTION_AMPLITUDE * sin(time * TAU / DIRECTION_PERIOD)


## Distance shown on the power bar, in tiles: from 0 up to `reach` and back down, repeating.
static func power(time: float, reach: float) -> float:
	var phase := fmod(time / POWER_PERIOD, 1.0)
	var t := phase * 2.0 if phase < 0.5 else 2.0 - phase * 2.0
	return t * reach
