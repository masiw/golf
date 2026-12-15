class_name CourseList
extends Resource
## The game's courses in playing order. The game starts on the first one.
## Every course file in res://courses/ belongs in this list (checked by tests/test_courses.gd).

@export var courses: Array[CourseData] = []
