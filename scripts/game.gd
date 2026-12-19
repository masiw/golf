extends Node
## Runs the round: the state machine, input, ball flight animation and the HUD.
## The rules themselves live in Clubs, ShotRules, Swing and Scoring, reached through Variants,
## which plays them exactly unless the developer switches a variant on in the dev menu (debug builds only).

enum State { AIM, SWING_DIRECTION, SWING_POWER, FLIGHT, DONE }

## Space reserved above and below the course for the HUD, in viewport pixels.
const TOP_HEIGHT := 230.0
const BOTTOM_HEIGHT := 420.0

const AIM_HINT := "Tap a bright tile to aim."

@export var course_list: CourseList = preload("res://courses/course_list.tres")
## Development aid: the course the first round is on (1-based).
@export_range(1, 3) var start_course := 1
## Development aid: the hole the first round starts on (1-based).
@export_range(1, 18) var start_hole := 1

## Index of the course being played in `course_list`.
var course_index := 0
## The course being played.
var course_data: CourseData
var hole: HoleData
var hole_index := 0
## Strokes taken on each finished hole this round.
var scores: Array[int] = []
var round_over := false
var state := State.AIM
var ball_cell := Vector2i.ZERO
## Where the ball sits: the centre of its tile, unless a variant keeps its exact position.
var ball_at := Vector2.ZERO
var variants := Variants.new()
var dev_menu: DevMenu
## Offers the dev menu. Only debug builds (the editor and debug exports) have it, never release builds.
var dev_tools := OS.is_debug_build()
var strokes := 0
var club := Clubs.Id.DRIVER
var target_cell := Vector2i(-1, -1)
var swing_time := 0.0
var swing_speed := 1.0
var aim_angle := 0.0
var shot_angle := 0.0
var shot_power := 0.0
var club_buttons: Array[Button] = []

@onready var course: CourseView = $CourseView
@onready var info_label: Label = %InfoLabel
@onready var lie_label: Label = %LieLabel
@onready var message_label: Label = %MessageLabel
@onready var club_row: HBoxContainer = %ClubRow
@onready var swing_button: Button = %SwingButton
@onready var result_panel: Control = %ResultPanel
@onready var result_label: Label = %ResultLabel
@onready var play_again_button: Button = %PlayAgainButton
@onready var version_label: Label = %VersionLabel


func _ready() -> void:
	course.tile_tapped.connect(_on_tile_tapped)
	swing_button.pressed.connect(_on_swing_pressed)
	play_again_button.pressed.connect(_on_result_button_pressed)
	get_viewport().size_changed.connect(_layout)
	version_label.text = "v%s" % ProjectSettings.get_setting("application/config/version")
	_build_club_buttons()
	if dev_tools:
		_add_dev_menu()
	_start_round(start_course - 1, start_hole)


func _process(delta: float) -> void:
	match state:
		State.SWING_DIRECTION:
			swing_time += delta * swing_speed
			course.beam_angle = Swing.beam_angle(aim_angle, swing_time)
		State.SWING_POWER:
			swing_time += delta * swing_speed
			course.power = Swing.power(swing_time, _max_range())


func _build_club_buttons() -> void:
	var group := ButtonGroup.new()
	for id: int in Clubs.Id.values():
		var button := Button.new()
		button.text = Clubs.NAMES[id]
		button.toggle_mode = true
		button.button_group = group
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_on_club_pressed.bind(id))
		club_row.add_child(button)
		club_buttons.append(button)


## Fits the course between the top and bottom HUD bars.
func _layout() -> void:
	if hole == null or hole.width() == 0:
		return
	var view := get_viewport().get_visible_rect().size
	var area := Rect2(0, TOP_HEIGHT, view.x, view.y - TOP_HEIGHT - BOTTOM_HEIGHT)
	var grid := Vector2(hole.width(), hole.height())
	var ts := floorf(minf(area.size.x / grid.x, area.size.y / grid.y))
	course.tile_size = ts
	course.position = (area.position + (area.size - grid * ts) / 2.0).floor()


## Starts a round on course `index` (0-based) at hole `first_hole` (1-based). Both are clamped.
func _start_round(index: int, first_hole: int) -> void:
	course_index = clampi(index, 0, course_list.courses.size() - 1)
	course_data = course_list.courses[course_index]
	hole_index = clampi(first_hole - 1, 0, course_data.holes.size() - 1)
	scores.clear()
	for i in hole_index:
		scores.append(course_data.holes[i].par)  # Skipped holes count as par.
	round_over = false
	_start_hole()


func _start_hole() -> void:
	hole = course_data.holes[hole_index]
	course.hole = hole
	_layout()
	strokes = 0
	result_panel.hide()
	_place_ball(hole.find_tile(TileKind.Type.TEE))
	_enter_aim(AIM_HINT)


func _enter_aim(message: String) -> void:
	if hole.get_tile(ball_cell) == TileKind.Type.HOLE and not variants.exact():
		_finish_hole()  # Left next to a small cup when the dev menu switched back to the whole tile.
		return
	state = State.AIM
	target_cell = Vector2i(-1, -1)
	course.ball_height = 0.0
	var hole_cell := hole.find_tile(TileKind.Type.HOLE)
	club = Clubs.suggest(_lie(), _distance_to(hole_cell))
	_set_message(message)
	_update_ui()


func _on_club_pressed(id: Clubs.Id) -> void:
	if state != State.AIM:
		return
	club = id
	if target_cell.x >= 0 and _distance_to(target_cell) > _max_range():
		target_cell = Vector2i(-1, -1)
		_set_message(AIM_HINT)
	_update_ui()


func _on_tile_tapped(cell: Vector2i) -> void:
	if state != State.AIM:
		return
	match variants.check_target(hole, ball_cell, ball_at, cell, _max_range()):
		ShotRules.Target.BALL_TILE:
			return
		ShotRules.Target.TREES:
			_set_message("You can't aim into the trees.")
			return
		ShotRules.Target.OUT_OF_RANGE:
			_set_message("Out of range for the %s." % Clubs.NAMES[club])
			return
	target_cell = cell
	_set_message("Press Swing.")
	_update_ui()


func _on_swing_pressed() -> void:
	match state:
		State.AIM:
			if target_cell.x < 0:
				_set_message(AIM_HINT)
				return
			state = State.SWING_DIRECTION
			swing_time = 0.0
			swing_speed = Clubs.swing_speed(_lie()) * variants.swing_speed(club)
			aim_angle = (ShotRules.cell_center(target_cell) - ball_at).angle()
			course.beam_angle = aim_angle
			course.target_distance = _distance_to(target_cell)
			course.beam_length = course.target_distance
			_set_message("Press to lock the direction.")
		State.SWING_DIRECTION:
			shot_angle = course.beam_angle
			state = State.SWING_POWER
			swing_time = 0.0
			course.power = 0.0
			course.beam_length = _max_range()
			_set_message("Press to set the distance.")
		State.SWING_POWER:
			shot_power = course.power
			_take_shot()
	_update_ui()


func _take_shot() -> void:
	strokes += 1
	var shot := variants.resolve(hole, ball_at, shot_angle, shot_power, club)
	_set_message("Blocked by the trees!" if shot.hit_trees else "")
	var start := ball_at
	var rolls := shot.carry_end.distance_to(shot.rest) > 0.01
	var fly_to := shot.carry_end if rolls else shot.rest
	var dist := start.distance_to(fly_to)
	var peak := 0.0 if club == Clubs.Id.PUTTER else clampf(dist / 6.0, 0.3, 1.0)

	state = State.FLIGHT
	var tween := create_tween()
	tween.tween_method(_set_flight.bind(start, fly_to, peak), 0.0, 1.0, 0.3 + dist * 0.08)
	if rolls:
		tween.tween_method(_set_flight.bind(fly_to, shot.rest, 0.0), 0.0, 1.0,
				0.3 + fly_to.distance_to(shot.rest) * 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(_on_ball_landed.bind(shot))


func _set_flight(t: float, from: Vector2, to: Vector2, peak: float) -> void:
	course.ball_pos = from.lerp(to, t)
	course.ball_height = sin(t * PI) * peak


func _on_ball_landed(shot: Variants.Shot) -> void:
	strokes += shot.penalty
	match shot.outcome:
		ShotRules.Outcome.HOLED:
			_place_ball(shot.landing)
			_finish_hole()
		ShotRules.Outcome.WATER:
			_penalty_drop(shot.next_cell,
					"Splash! +1 penalty stroke. Dropped where the ball crossed into the water.")
		ShotRules.Outcome.OUT_OF_BOUNDS:
			_penalty_drop(shot.next_cell, "Out of bounds! +1 penalty stroke. Replay from the previous spot.")
		_:
			_place_ball(shot.landing, shot.rest)
			if variants.exact() and _lie() == TileKind.Type.GREEN and message_label.text == "":
				_set_message("%.1f tiles from the cup." % _distance_to(hole.find_tile(TileKind.Type.HOLE)))
			_enter_aim(message_label.text if message_label.text != "" else AIM_HINT)


func _penalty_drop(cell: Vector2i, message: String) -> void:
	_set_message(message)
	_update_ui()
	var tween := create_tween()
	tween.tween_interval(0.8)
	tween.tween_callback(func() -> void:
		# Replayed from the same spot, or dropped on a tile's centre.
		_place_ball(cell, ball_at if cell == ball_cell else Vector2.INF)
		_enter_aim(message))


func _finish_hole() -> void:
	state = State.DONE
	scores.append(strokes)
	result_label.text = "%s\n%s (par %d)\nRound: %s" % [Scoring.score_name(strokes, hole.par),
			Scoring.strokes_text(strokes), hole.par, Scoring.format_to_par(_round_to_par())]
	var last_hole := hole_index == course_data.holes.size() - 1
	play_again_button.text = "Final score" if last_hole else "Next hole"
	result_panel.show()
	_set_message("")
	_update_ui()


func _on_result_button_pressed() -> void:
	if round_over:
		_start_round(0 if _last_course() else course_index + 1, 1)
	elif hole_index == course_data.holes.size() - 1:
		_show_final_score()
	else:
		hole_index += 1
		_start_hole()


func _show_final_score() -> void:
	round_over = true
	var total := Scoring.total(scores)
	var text := "%s complete\n%s (%s)" % [
			course_data.course_name, Scoring.strokes_text(total), Scoring.format_to_par(_round_to_par())]
	if Scoring.shows_out_in(course_data.holes.size()):
		var front := Scoring.front_nine(scores)
		text += "\nOut %d   In %d" % [front, total - front]
	if dev_tools:
		var each: PackedStringArray = []
		for s in scores:
			each.append(str(s))
		_set_message("%s\nHoles in one: %d" % ["  ".join(each), scores.count(1)])
	result_label.text = text
	play_again_button.text = "Play again" if _last_course() else "Next course"


func _last_course() -> bool:
	return course_index == course_list.courses.size() - 1


func _round_to_par() -> int:
	return Scoring.round_to_par(scores, course_data.holes)


func _update_ui() -> void:
	var lie := _lie()
	info_label.text = "Hole %d: %s   Par %d" % [hole_index + 1, hole.hole_name, hole.par]
	lie_label.text = "Strokes %d   Round %s   %s   %s %.1f" % [
			strokes, Scoring.format_to_par(_round_to_par()), TileKind.NAMES[lie], Clubs.NAMES[club], _max_range()]
	for id in club_buttons.size():
		var button := club_buttons[id]
		button.disabled = state != State.AIM or not Clubs.is_allowed(id, lie)
		button.set_pressed_no_signal(id == club)

	match state:
		State.SWING_DIRECTION: swing_button.text = "Lock direction"
		State.SWING_POWER: swing_button.text = "Hit!"
		_: swing_button.text = "Swing"
	swing_button.disabled = state == State.FLIGHT or state == State.DONE

	course.range_radius = _max_range() if state == State.AIM else 0.0
	course.target_cell = target_cell if state != State.FLIGHT else Vector2i(-1, -1)
	course.beam_visible = state == State.SWING_DIRECTION or state == State.SWING_POWER
	course.power_visible = state == State.SWING_POWER


func _set_message(text: String) -> void:
	message_label.text = text


## `at` is the ball's exact spot, kept only while a variant asks for it; otherwise the ball sits on the tile's centre.
func _place_ball(cell: Vector2i, at := Vector2.INF) -> void:
	ball_cell = cell
	ball_at = variants.ball_point(cell, at)
	course.ball_pos = ball_at
	course.ball_height = 0.0


func _lie() -> TileKind.Type:
	return variants.lie(hole, ball_cell)


func _distance_to(cell: Vector2i) -> float:
	return variants.distance(ball_at, cell)


func _max_range() -> float:
	return Clubs.max_range(club, _lie())


## Debug builds only: a Dev button that opens the variants and lets the developer move between holes and courses.
func _add_dev_menu() -> void:
	course_list = Variants.with_stretched_course(course_list)
	dev_menu = DevMenu.new()
	dev_menu.variants = variants
	result_panel.get_parent().add_child(dev_menu)
	dev_menu.set_courses(course_list)
	dev_menu.variants_changed.connect(_on_variants_changed)
	dev_menu.jump_requested.connect(_jump)
	dev_menu.restart_requested.connect(_restart)


func _on_variants_changed() -> void:
	course.cup_radius = variants.cup_radius()
	if state in [State.AIM, State.SWING_DIRECTION, State.SWING_POWER]:
		# Before the shot is hit, the ball is placed again (back on its tile's centre with the whole-tile cup)
		# and aiming starts again, so what is shown matches the shot.
		_place_ball(ball_cell, ball_at)
		_enter_aim(AIM_HINT)


## Moves `step` holes on (0 replays this one), also from the final score. A skipped hole counts as par;
## going back forgets its score. There is no next hole after the last.
func _jump(step: int) -> void:
	if step > 0 and hole_index == course_data.holes.size() - 1:
		return
	round_over = false
	_stop_tweens()
	var next := clampi(hole_index + step, 0, course_data.holes.size() - 1)
	if next > hole_index and scores.size() == hole_index:
		scores.append(hole.par)
	scores.resize(mini(scores.size(), next))
	hole_index = next
	_start_hole()


func _restart(index: int) -> void:
	_stop_tweens()
	_start_round(index, 1)


func _stop_tweens() -> void:
	for tween in get_tree().get_processed_tweens():
		tween.kill()
