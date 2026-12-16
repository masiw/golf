@tool
class_name HoleData
extends Resource
## One hole, stored as rows of characters (see TileKind.CHAR_TO_TYPE).
## Setting a property emits `changed`, so the course tool's view can follow edits.

@export var hole_name := "Hole 1":
	set(value):
		hole_name = value
		emit_changed()
## 0 is not a valid par, so the course check fails for a hole that leaves it out, and the editor always
## writes a hole's par to its file (it leaves out values equal to the default).
@export var par := 0:
	set(value):
		par = value
		emit_changed()
@export var rows := PackedStringArray():
	set(value):
		rows = value
		emit_changed()


func width() -> int:
	return rows[0].length() if rows.size() > 0 else 0


func height() -> int:
	return rows.size()


func is_inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width() and cell.y < height()


## Anything outside the grid counts as out of bounds.
func get_tile(cell: Vector2i) -> TileKind.Type:
	if not is_inside(cell):
		return TileKind.Type.OUT_OF_BOUNDS
	return TileKind.from_char(rows[cell.y][cell.x])


func find_tile(type: TileKind.Type) -> Vector2i:
	for y in height():
		for x in width():
			if get_tile(Vector2i(x, y)) == type:
				return Vector2i(x, y)
	return Vector2i(-1, -1)
