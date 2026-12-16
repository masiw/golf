@tool
extends EditorPlugin
## The course tool's "Course" tab next to 2D, 3D and Script. Only wiring: everything it shows is in hole_view.gd.
##
## Enabled plugins also load in headless editor runs (the import in tools/run_tests.sh and CI, exports),
## so _enter_tree only builds the UI: no file access, saving or playing here.

const HoleView := preload("res://addons/course_tool/hole_view.gd")

var _view: HoleView


func _enter_tree() -> void:
	_view = HoleView.new()
	_view.hide()
	EditorInterface.get_editor_main_screen().add_child(_view)


func _exit_tree() -> void:
	if _view != null:
		# queue_free() also takes the view out of the main screen; it stops following its hole when it leaves.
		_view.queue_free()
		_view = null


func _has_main_screen() -> bool:
	return true


func _get_plugin_name() -> String:
	return "Course"


func _get_plugin_icon() -> Texture2D:
	return EditorInterface.get_editor_theme().get_icon("TileMapLayer", "EditorIcons")


func _make_visible(visible: bool) -> void:
	if _view != null:
		_view.visible = visible


func _handles(object: Object) -> bool:
	return object is HoleData


## Called with null when the selection is cleared: keep the last hole shown.
func _edit(object: Object) -> void:
	if object is HoleData and _view != null:
		_view.hole = object
