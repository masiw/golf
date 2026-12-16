@tool
class_name CourseData
extends Resource
## A full course: the holes in playing order.

@export var course_name := "Golf"
@export var holes: Array[HoleData] = []


func total_par() -> int:
	var total := 0
	for hole in holes:
		total += hole.par
	return total
