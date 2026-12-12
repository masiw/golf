extends "res://tests/gd_test.gd"


func test_tables_cover_every_club() -> void:
	var count := Clubs.Id.size()
	assert_eq(Clubs.NAMES.size(), count, "NAMES")
	assert_eq(Clubs.RANGE.size(), count, "RANGE")
	for lie: TileKind.Type in TileKind.Type.values():
		if not TileKind.is_playable(lie):
			continue
		assert_true(Clubs.LIE_DISTANCE.has(lie), "LIE_DISTANCE row for %s" % TileKind.NAMES[lie])
		if Clubs.LIE_DISTANCE.has(lie):
			assert_eq(Clubs.LIE_DISTANCE[lie].size(), count, "LIE_DISTANCE row for %s" % TileKind.NAMES[lie])


## A missing row would silently make max_range() 0 for every club on that lie.
func test_every_playable_lie_has_a_usable_club() -> void:
	for lie: TileKind.Type in TileKind.Type.values():
		if not TileKind.is_playable(lie):
			continue
		var lie_name: String = TileKind.NAMES[lie]
		assert_true(Clubs.LIE_DISTANCE.has(lie), "LIE_DISTANCE has no row for " + lie_name)
		var usable := false
		for club: Clubs.Id in Clubs.Id.values():
			usable = usable or Clubs.is_allowed(club, lie)
		assert_true(usable, "no club can be used from " + lie_name)


func test_ranges_from_tee_get_shorter_down_the_bag() -> void:
	var order: Array[Clubs.Id] = [Clubs.Id.DRIVER, Clubs.Id.WOOD, Clubs.Id.IRON, Clubs.Id.WEDGE]
	for i in order.size() - 1:
		var longer := Clubs.max_range(order[i], TileKind.Type.TEE)
		var shorter := Clubs.max_range(order[i + 1], TileKind.Type.TEE)
		assert_true(longer > shorter, "%s should out-reach %s from the tee" % [
				Clubs.NAMES[order[i]], Clubs.NAMES[order[i + 1]]])


func test_worse_lies_reduce_reach() -> void:
	for club: Clubs.Id in Clubs.Id.values():
		if club == Clubs.Id.PUTTER:
			continue
		var fairway := Clubs.max_range(club, TileKind.Type.FAIRWAY)
		var rough := Clubs.max_range(club, TileKind.Type.ROUGH)
		var deep_rough := Clubs.max_range(club, TileKind.Type.DEEP_ROUGH)
		assert_true(rough < fairway, Clubs.NAMES[club] + " reaches as far from rough as from fairway")
		assert_true(deep_rough < rough, Clubs.NAMES[club] + " reaches as far from deep rough as from rough")


func test_every_club_usable_from_fringe() -> void:
	for club: Clubs.Id in Clubs.Id.values():
		assert_true(Clubs.is_allowed(club, TileKind.Type.FRINGE), Clubs.NAMES[club])


func test_putter_only_from_green_and_fringe() -> void:
	for lie: TileKind.Type in TileKind.Type.values():
		var expected := lie == TileKind.Type.GREEN or lie == TileKind.Type.FRINGE
		assert_eq(Clubs.is_allowed(Clubs.Id.PUTTER, lie), expected, TileKind.NAMES[lie])


func test_only_putter_on_green() -> void:
	for club: Clubs.Id in Clubs.Id.values():
		assert_eq(Clubs.is_allowed(club, TileKind.Type.GREEN), club == Clubs.Id.PUTTER, Clubs.NAMES[club])


func test_unplayable_lies_allow_no_club() -> void:
	for lie in [TileKind.Type.WATER, TileKind.Type.TREES, TileKind.Type.OUT_OF_BOUNDS, TileKind.Type.HOLE]:
		for club: Clubs.Id in Clubs.Id.values():
			assert_false(Clubs.is_allowed(club, lie), "%s from %s" % [Clubs.NAMES[club], TileKind.NAMES[lie]])


func test_max_range_applies_lie_multiplier() -> void:
	assert_almost(Clubs.max_range(Clubs.Id.DRIVER, TileKind.Type.TEE), 9.0)
	assert_almost(Clubs.max_range(Clubs.Id.DRIVER, TileKind.Type.ROUGH), 9.0 * 0.6)


func test_suggest_picks_shortest_club_that_reaches() -> void:
	assert_eq(Clubs.suggest(TileKind.Type.FAIRWAY, 3.0), Clubs.Id.WEDGE)
	assert_eq(Clubs.suggest(TileKind.Type.FAIRWAY, 5.0), Clubs.Id.IRON)
	assert_eq(Clubs.suggest(TileKind.Type.GREEN, 2.0), Clubs.Id.PUTTER)


func test_suggest_falls_back_to_longest_club() -> void:
	assert_eq(Clubs.suggest(TileKind.Type.TEE, 100.0), Clubs.Id.DRIVER)
	# In deep rough the iron (6.0 * 0.65) out-reaches the driver (9.0 * 0.4).
	assert_eq(Clubs.suggest(TileKind.Type.DEEP_ROUGH, 100.0), Clubs.Id.IRON)


func test_harder_lies_swing_faster() -> void:
	assert_almost(Clubs.swing_speed(TileKind.Type.FAIRWAY), 1.0)
	var hard: Array[TileKind.Type] = [TileKind.Type.ROUGH, TileKind.Type.DEEP_ROUGH, TileKind.Type.BUNKER]
	for lie: TileKind.Type in TileKind.Type.values():
		if lie in hard:
			continue
		for hard_lie in hard:
			assert_true(Clubs.swing_speed(hard_lie) > Clubs.swing_speed(lie), "%s should swing faster than %s" % [
					TileKind.NAMES[hard_lie], TileKind.NAMES[lie]])
