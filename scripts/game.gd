extends Node
## Runs one hole: tile selection, the two-step swing (direction, then power),
## ball flight and the landing rules (trees, water, out of bounds, hole).

enum State { AIM, SWING_DIRECTION, SWING_POWER, FLIGHT, DONE }

## Space reserved above and below the course for the HUD, in viewport pixels.
const TOP_HEIGHT := 230.0
const BOTTOM_HEIGHT := 420.0

## Half-width of the aiming beam's sweep either side of the target.
const DIRECTION_AMPLITUDE := deg_to_rad(18.0)
## Seconds for one full left-right-left sweep (at swing speed 1).
const DIRECTION_PERIOD := 1.6
## Seconds for the power bar to go out to max range and back (at swing speed 1).
const POWER_PERIOD := 1.4

const AIM_HINT := "Tap a bright tile to aim."

@export var course_data: CourseData = preload("res://courses/main_course.tres")
## Development aid: the hole a new round starts on (1-based).
@export_range(1, 18) var start_hole := 1

var hole: HoleData
var hole_index := 0
## Strokes taken on each finished hole this round.
var scores: Array[int] = []
var round_over := false
var state := State.AIM
var ball_cell := Vector2i.ZERO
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


func _ready() -> void:
	course.tile_tapped.connect(_on_tile_tapped)
	swing_button.pressed.connect(_on_swing_pressed)
	play_again_button.pressed.connect(_on_result_button_pressed)
	get_viewport().size_changed.connect(_layout)
	_build_club_buttons()
	_start_round()


func _process(delta: float) -> void:
	match state:
		State.SWING_DIRECTION:
			swing_time += delta * swing_speed
			course.beam_angle = aim_angle + DIRECTION_AMPLITUDE * sin(swing_time * TAU / DIRECTION_PERIOD)
		State.SWING_POWER:
			swing_time += delta * swing_speed
			var phase := fmod(swing_time / POWER_PERIOD, 1.0)
			var t := phase * 2.0 if phase < 0.5 else 2.0 - phase * 2.0
			course.power = t * _max_range()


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


func _start_round() -> void:
	hole_index = clampi(start_hole - 1, 0, course_data.holes.size() - 1)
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
	state = State.AIM
	target_cell = Vector2i(-1, -1)
	course.ball_height = 0.0
	var hole_cell := hole.find_tile(TileKind.Type.HOLE)
	club = Clubs.suggest(_lie(), Vector2(ball_cell).distance_to(Vector2(hole_cell)))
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
	if state != State.AIM or cell == ball_cell:
		return
	if hole.get_tile(cell) == TileKind.Type.TREES:
		_set_message("You can't aim into the trees.")
		return
	if _distance_to(cell) > _max_range() + 0.01:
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
			swing_speed = Clubs.swing_speed(_lie())
			aim_angle = (Vector2(target_cell) - Vector2(ball_cell)).angle()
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
	var start := _cell_center(ball_cell)
	var end := start + Vector2.from_angle(shot_angle) * shot_power
	var path := _cells_on_path(start, end)

	# Trees stop the ball on the last tile before them.
	var landing := ball_cell
	var hit_trees := false
	for cell in path:
		if hole.is_inside(cell) and hole.get_tile(cell) == TileKind.Type.TREES:
			hit_trees = true
			break
		landing = cell

	_set_message("Blocked by the trees!" if hit_trees else "")
	var fly_to := _cell_center(landing) if hole.is_inside(landing) else end
	var dist := start.distance_to(fly_to)
	var peak := 0.0 if club == Clubs.Id.PUTTER else clampf(dist / 6.0, 0.3, 1.0)

	state = State.FLIGHT
	var tween := create_tween()
	tween.tween_method(_set_flight.bind(start, fly_to, peak), 0.0, 1.0, 0.3 + dist * 0.08)
	tween.tween_callback(_on_ball_landed.bind(landing, path))


func _set_flight(t: float, from: Vector2, to: Vector2, peak: float) -> void:
	course.ball_pos = from.lerp(to, t)
	course.ball_height = sin(t * PI) * peak


func _on_ball_landed(landing: Vector2i, path: Array[Vector2i]) -> void:
	match hole.get_tile(landing):
		TileKind.Type.HOLE:
			_place_ball(landing)
			_finish_hole()
		TileKind.Type.WATER:
			strokes += 1
			_penalty_drop(_water_drop_cell(path, landing),
					"Splash! +1 penalty stroke. Dropped where the ball crossed into the water.")
		TileKind.Type.OUT_OF_BOUNDS:
			strokes += 1
			_penalty_drop(ball_cell, "Out of bounds! +1 penalty stroke. Replay from the previous spot.")
		_:
			_place_ball(landing)
			_enter_aim(message_label.text if message_label.text != "" else AIM_HINT)


func _penalty_drop(cell: Vector2i, message: String) -> void:
	_set_message(message)
	_update_ui()
	var tween := create_tween()
	tween.tween_interval(0.8)
	tween.tween_callback(func() -> void:
		_place_ball(cell)
		_enter_aim(message))


## The last dry, playable tile the ball passed over before landing in the water
## (golf rule 17: drop where the ball last crossed into the penalty area).
## Falls back to the previous spot if there is none.
func _water_drop_cell(path: Array[Vector2i], landing: Vector2i) -> Vector2i:
	var drop := ball_cell
	for cell in path:
		if cell == landing:
			break
		if hole.is_inside(cell) and TileKind.is_playable(hole.get_tile(cell)):
			drop = cell
	return drop


## Every tile the straight line from start to end passes through, excluding the ball's tile.
func _cells_on_path(start: Vector2, end: Vector2) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var steps := maxi(1, ceili(start.distance_to(end) / 0.05))
	for i in range(1, steps + 1):
		var cell := Vector2i(start.lerp(end, float(i) / steps).floor())
		if cell != ball_cell and (cells.is_empty() or cells.back() != cell):
			cells.append(cell)
	return cells


func _finish_hole() -> void:
	state = State.DONE
	scores.append(strokes)
	result_label.text = "%s\n%s (par %d)\nRound: %s" % [
			_score_name(), _strokes_text(strokes), hole.par, _format_to_par(_round_to_par())]
	var last_hole := hole_index == course_data.holes.size() - 1
	play_again_button.text = "Final score" if last_hole else "Next hole"
	result_panel.show()
	_set_message("")
	_update_ui()


func _on_result_button_pressed() -> void:
	if round_over:
		_start_round()
	elif hole_index == course_data.holes.size() - 1:
		_show_final_score()
	else:
		hole_index += 1
		_start_hole()


func _show_final_score() -> void:
	round_over = true
	var total := 0
	for s in scores:
		total += s
	var front := 0
	for i in mini(9, scores.size()):
		front += scores[i]
	result_label.text = "Round complete\n%s (%s)\nOut %d   In %d" % [
			_strokes_text(total), _format_to_par(_round_to_par()), front, total - front]
	play_again_button.text = "Play again"


## Strokes over (+) or under (-) par for the holes finished so far.
func _round_to_par() -> int:
	var diff := 0
	for i in scores.size():
		diff += scores[i] - course_data.holes[i].par
	return diff


func _strokes_text(count: int) -> String:
	return "1 stroke" if count == 1 else "%d strokes" % count


func _format_to_par(diff: int) -> String:
	if diff == 0:
		return "E"
	return "%+d" % diff


func _score_name() -> String:
	if strokes == 1:
		return "Hole in one!"
	var diff := strokes - hole.par
	match diff:
		-3: return "Albatross!"
		-2: return "Eagle!"
		-1: return "Birdie!"
		0: return "Par"
		1: return "Bogey"
		2: return "Double bogey"
		3: return "Triple bogey"
	return "+%d" % diff if diff > 0 else "%d" % diff


func _update_ui() -> void:
	var lie := _lie()
	info_label.text = "Hole %d: %s   Par %d" % [hole_index + 1, hole.hole_name, hole.par]
	lie_label.text = "Strokes %d   Round %s   %s   %s %.1f" % [
			strokes, _format_to_par(_round_to_par()), TileKind.NAMES[lie], Clubs.NAMES[club], _max_range()]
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


func _place_ball(cell: Vector2i) -> void:
	ball_cell = cell
	course.ball_pos = _cell_center(cell)
	course.ball_height = 0.0


func _lie() -> TileKind.Type:
	return hole.get_tile(ball_cell)


func _max_range() -> float:
	return Clubs.max_range(club, _lie())


func _distance_to(cell: Vector2i) -> float:
	return Vector2(ball_cell).distance_to(Vector2(cell))


func _cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell) + Vector2(0.5, 0.5)
