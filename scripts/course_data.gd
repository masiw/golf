@tool
class_name CourseData
extends Resource
## A full course: the holes in playing order.
## Setting a property emits `changed`, so the course tool's list can follow edits. Changing the array in place
## (append, remove_at) does not: assign a new one.

@export var course_name := "Golf":
	set(value):
		course_name = value
		emit_changed()
@export var holes: Array[HoleData] = []:
	set(value):
		holes = value
		emit_changed()


func total_par() -> int:
	var total := 0
	for hole in holes:
		total += hole.par
	return total
