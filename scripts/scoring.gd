class_name Scoring
extends RefCounted
## Score names, round totals and how scores are written.
## Behaviour is specified in openspec/specs/scoring.

## Holes counted as "Out" on the final scorecard; the rest are "In".
const FRONT_NINE := 9


## Name for a finished hole, such as "Birdie!". A hole in one wins over any other name.
static func score_name(strokes: int, par: int) -> String:
	if strokes == 1:
		return "Hole in one!"
	var diff := strokes - par
	match diff:
		-3: return "Albatross!"
		-2: return "Eagle!"
		-1: return "Birdie!"
		0: return "Par"
		1: return "Bogey"
		2: return "Double bogey"
		3: return "Triple bogey"
	return "+%d" % diff if diff > 0 else "%d" % diff


## Strokes over (+) or under (-) par for the holes finished so far. `scores[i]` is the score on `holes[i]`.
static func round_to_par(scores: Array[int], holes: Array[HoleData]) -> int:
	var diff := 0
	for i in scores.size():
		diff += scores[i] - holes[i].par
	return diff


## "E" when level with par, otherwise signed, such as "+2" or "-1".
static func format_to_par(diff: int) -> String:
	if diff == 0:
		return "E"
	return "%+d" % diff


static func strokes_text(count: int) -> String:
	return "1 stroke" if count == 1 else "%d strokes" % count


static func total(scores: Array[int]) -> int:
	var sum := 0
	for s in scores:
		sum += s
	return sum


## Strokes on the first nine holes ("Out"), or on all holes played if fewer.
static func front_nine(scores: Array[int]) -> int:
	var sum := 0
	for i in mini(FRONT_NINE, scores.size()):
		sum += scores[i]
	return sum


## Whether the final score splits a course of `hole_count` holes into Out and In: only above nine holes.
static func shows_out_in(hole_count: int) -> bool:
	return hole_count > FRONT_NINE
