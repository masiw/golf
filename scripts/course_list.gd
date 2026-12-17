@tool
class_name CourseList
extends Resource
## The game's courses in playing order. The game starts on the first one.
## Every course file in res://courses/ belongs in this list (checked by tests/test_courses.gd).
## Setting `courses` emits `changed`, so the course tool's list can follow edits. Changing the array in place
## (append, remove_at) does not: assign a new one.

@export var courses: Array[CourseData] = []:
	set(value):
		courses = value
		emit_changed()
