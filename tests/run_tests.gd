extends SceneTree
## Headless test runner. Runs every test_* method of every res://tests/test_*.gd.
##
##   godot --headless --path . --fixed-fps 60 -s res://tests/run_tests.gd [-- <filter>]
##
## <filter> keeps only tests whose "file:method" contains it.
## A test may await (e.g. wait_until() in gd_test.gd) to let frames, tweens and timers run.
## --fixed-fps makes every frame 1/60 s of game time without waiting for real time, so that's fast.
## Any engine or script error logged during a test fails that test, so a
## crashing test can't pass silently. Exit code is 0 when everything passes.

const TEST_DIR := "res://tests/"


class ErrorCounter extends Logger:
	var _mutex := Mutex.new()
	var _errors: Array[String] = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		_mutex.lock()
		_errors.append("%s (%s:%d in %s)" % [rationale if rationale != "" else code, file, line, function])
		_mutex.unlock()

	func take() -> Array[String]:
		_mutex.lock()
		var out := _errors.duplicate()
		_errors.clear()
		_mutex.unlock()
		return out


var _done := false


# Tests run on the first frame rather than in _initialize, so nodes added to the
# tree get _ready() like they do in the game.
func _process(_delta: float) -> bool:
	if not _done:
		_done = true
		_run()
	return false


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var filter := args[0] if args.size() > 0 else ""
	var errors := ErrorCounter.new()
	OS.add_logger(errors)

	var passed := 0
	var failed: Array[String] = []
	var files := Array(DirAccess.get_files_at(TEST_DIR))
	files.sort()
	for file: String in files:
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		errors.take()
		var script: GDScript = load(TEST_DIR + file)
		# Errors while loading (parse errors, _static_init) fail the whole suite.
		var load_errors := errors.take()
		if script == null or not script.can_instantiate() or not load_errors.is_empty():
			var problems: Array[String] = ["could not load script"]
			for e in load_errors:
				problems.append("error logged: " + e)
			failed.append("%s\n    %s" % [file, "\n    ".join(problems)])
			continue
		for method in script.get_script_method_list():
			var test_name: String = method.name
			var full_name := "%s:%s" % [file.get_basename(), test_name]
			if not test_name.begins_with("test_") or (filter != "" and not full_name.contains(filter)):
				continue
			errors.take()
			var suite: RefCounted = script.new()
			suite._tree = self
			# Returns at once for a plain test; waits until the end for one that awaits.
			await suite.call(test_name)
			suite._cleanup()
			var problems: Array[String] = suite.failures.duplicate()
			for e in errors.take():
				problems.append("error logged: " + e)
			if problems.is_empty():
				passed += 1
			else:
				failed.append("%s\n    %s" % [full_name, "\n    ".join(problems)])

	OS.remove_logger(errors)
	for f in failed:
		print("FAIL ", f)
	print("\n%d passed, %d failed" % [passed, failed.size()])
	if passed + failed.size() == 0:
		print("No tests matched.")
	quit(1 if not failed.is_empty() or passed == 0 else 0)
