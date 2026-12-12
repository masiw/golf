extends "res://tests/gd_test.gd"


func test_every_type_has_char_colour_and_name() -> void:
	var chars := TileKind.CHAR_TO_TYPE.values()
	for type: TileKind.Type in TileKind.Type.values():
		assert_true(type in chars, "map char for type %d" % type)
		assert_true(TileKind.COLORS.has(type), "colour for type %d" % type)
		assert_true(TileKind.NAMES.has(type), "name for type %d" % type)


func test_map_chars_are_unique() -> void:
	var seen := {}
	for c: String in TileKind.CHAR_TO_TYPE:
		var type: TileKind.Type = TileKind.CHAR_TO_TYPE[c]
		assert_false(seen.has(type), "type %d has two chars" % type)
		seen[type] = c


func test_unknown_char_is_out_of_bounds() -> void:
	assert_eq(TileKind.from_char("?"), TileKind.Type.OUT_OF_BOUNDS)


func test_playable() -> void:
	assert_true(TileKind.is_playable(TileKind.Type.FAIRWAY))
	assert_true(TileKind.is_playable(TileKind.Type.BUNKER))
	assert_false(TileKind.is_playable(TileKind.Type.WATER))
	assert_false(TileKind.is_playable(TileKind.Type.TREES))
	assert_false(TileKind.is_playable(TileKind.Type.HOLE))
