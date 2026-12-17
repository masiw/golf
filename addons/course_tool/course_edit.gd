@tool
extends RefCounted
## The course tool's rules for courses: names of new files, the new blank hole, the order of holes and
## courses, and which holes are drafts.
##
## Static functions only. Those on arrays find an item by identity, not by index, so undo steps stay right
## when a hole or course was created in between. They return a new array and never change the one given.
## Preloaded rather than a class_name, like hole_edit.gd.

const HoleEdit := preload("res://addons/course_tool/hole_edit.gd")

## A new hole's width and height in tiles: the width and the shortest height of the existing holes.
const NEW_HOLE_SIZE := Vector2i(10, 12)
const NEW_HOLE_NAME := "New hole"


## The path in `dir` for a new file: `prefix`, the highest number in use plus one (at least two digits) and
## ".tres". The number of a deleted file below the highest is not used again, so files keep sorting by age.
static func next_file(dir: String, prefix: String) -> String:
	var number := 0
	for file in DirAccess.get_files_at(dir):
		if not file.begins_with(prefix) or file.get_extension() != "tres":
			continue
		var digits := file.get_basename().trim_prefix(prefix)
		if digits.is_valid_int():
			number = maxi(number, digits.to_int())
	var path := ""
	# A deleted file's resource can still be in use, e.g. in the undo history. It keeps its path.
	while path.is_empty() or ResourceLoader.has_cached(path):
		number += 1
		path = dir.path_join("%s%02d.tres" % [prefix, number])
	return path


## A new hole: every tile rough, par 0. Broken on purpose until it is drawn.
static func blank_hole() -> HoleData:
	var hole := HoleData.new()
	hole.hole_name = NEW_HOLE_NAME
	hole.rows = blank_rows()
	return hole


static func blank_rows() -> PackedStringArray:
	var rows := PackedStringArray()
	for y in NEW_HOLE_SIZE.y:
		rows.append(HoleEdit.FILL.repeat(NEW_HOLE_SIZE.x))
	return rows


## Whether `resource` is a file of its own, which it can be saved to: not without a path, nor inside another file.
static func has_own_file(resource: Resource) -> bool:
	return resource != null and not resource.resource_path.is_empty() and not resource.resource_path.contains("::")


## Whether `item` can move by `step` (-1 up, 1 down) and stay in `items`.
static func can_move(items: Array, item: Resource, step: int) -> bool:
	var index := items.find(item)
	return index >= 0 and index + step >= 0 and index + step < items.size()


## Whether `hole` can be taken off `course`: not the only hole, as a course keeps one, nor a hole inside another
## file, which would have no file left to be a draft in.
static func can_remove(course: CourseData, hole: HoleData) -> bool:
	return course != null and has_own_file(hole) and course.holes.size() > 1 and course.holes.has(hole)


## `items` with `item` moved to `index`. Unchanged when it is not in there.
static func moved(items: Array, item: Resource, index: int) -> Array:
	if not items.has(item):
		return items
	return inserted(without(items, item), item, index)


## `items` without `item`.
static func without(items: Array, item: Resource) -> Array:
	var out := items.duplicate()
	out.erase(item)
	return out


## `items` with `item` added at `index`, or at the nearest end when there is no such index.
static func inserted(items: Array, item: Resource, index: int) -> Array:
	var out := items.duplicate()
	out.insert(clampi(index, 0, out.size()), item)
	return out


## The holes among `holes` that are on no course of `list`, in their order.
static func drafts(list: CourseList, holes: Array[HoleData]) -> Array[HoleData]:
	var out: Array[HoleData] = []
	for hole in holes:
		if not is_on_a_course(list, hole):
			out.append(hole)
	return out


static func is_on_a_course(list: CourseList, hole: HoleData) -> bool:
	for course in list.courses:
		if course != null and course.holes.has(hole):
			return true
	return false
