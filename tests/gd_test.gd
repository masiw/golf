extends RefCounted
## Base class for test suites. Each test_*.gd in res://tests/ extends this file
## and defines test_* methods; run_tests.gd runs each method on a fresh instance.

var failures: Array[String] = []
var _nodes: Array[Node] = []
var _tree: SceneTree


func assert_true(value: bool, message := "") -> void:
	if not value:
		_fail("expected true", message)


func assert_false(value: bool, message := "") -> void:
	if value:
		_fail("expected false", message)


func assert_eq(actual: Variant, expected: Variant, message := "") -> void:
	if typeof(actual) != typeof(expected) or actual != expected:
		_fail("expected %s, got %s" % [var_to_str(expected), var_to_str(actual)], message)


func assert_ne(actual: Variant, unexpected: Variant, message := "") -> void:
	if typeof(actual) == typeof(unexpected) and actual == unexpected:
		_fail("did not expect %s" % var_to_str(actual), message)


func assert_almost(actual: float, expected: float, epsilon := 0.0001, message := "") -> void:
	# Written as "not within" so NaN (where every comparison is false) fails.
	if not (absf(actual - expected) <= epsilon):
		_fail("expected %f (±%f), got %f" % [expected, epsilon, actual], message)


func fail(message: String) -> void:
	_fail("failed", message)


## Runs frames until `condition` returns true or `timeout` seconds of game time have passed,
## and returns whether the condition was met. Use it with await to let tweens and timers run:
##   assert_true(await wait_until(func() -> bool: return main.state == main.State.AIM), "back to aiming")
## Don't await a signal directly in a test: if it never fires, the whole run hangs.
func wait_until(condition: Callable, timeout := 5.0) -> bool:
	var waited := 0.0
	while not condition.call():
		if waited >= timeout:
			return false
		await _tree.process_frame
		waited += _tree.root.get_process_delta_time()
	return true


## Adds `node` to the scene tree (so _ready runs) and frees it after the test.
func add_node(node: Node) -> Node:
	_tree.root.add_child(node)
	_nodes.append(node)
	return node


func _fail(what: String, message: String) -> void:
	failures.append(what if message == "" else "%s: %s" % [message, what])


func _cleanup() -> void:
	for node in _nodes:
		if is_instance_valid(node):
			node.free()
	_nodes.clear()
