@tool
extends EditorPlugin
## The course tool's "Course" tab next to 2D, 3D and Script. Only wiring: the tab is hole_panel.gd, and the
## editor's save and quit go through it, so holes and courses edited in the tab are saved with the project.
##
## Enabled plugins also load in headless editor runs (the import in tools/run_tests.sh and CI, exports),
## so _enter_tree only builds the UI: no file access, saving or playing here. The courses are loaded when the
## tab is first opened, and the save hooks below are only called by the editor's own save and quit.

const HolePanel := preload("res://addons/course_tool/hole_panel.gd")

var _panel: HolePanel


func _enter_tree() -> void:
	_panel = HolePanel.new()
	# Every edit in the tab becomes a step of the editor's undo history.
	_panel.undo_redo = get_undo_redo()
	_panel.hole_chosen.connect(_on_hole_chosen)
	_panel.files_changed.connect(_on_files_changed)
	_panel.hide()
	EditorInterface.get_editor_main_screen().add_child(_panel)


func _exit_tree() -> void:
	if _panel != null:
		# queue_free() also takes the panel out of the main screen; it stops following its hole when it leaves.
		_panel.queue_free()
		_panel = null


func _has_main_screen() -> bool:
	return true


func _get_plugin_name() -> String:
	return "Course"


func _get_plugin_icon() -> Texture2D:
	return EditorInterface.get_editor_theme().get_icon("TileMapLayer", "EditorIcons")


func _make_visible(visible: bool) -> void:
	if _panel == null:
		return
	# Not loaded yet, or there was no course list the last time: look (again).
	if visible and _panel.course_list == null:
		_panel.load_course_list()
	_panel.visible = visible


func _handles(object: Object) -> bool:
	return object is HoleData


## Called with null when the selection is cleared: keep the last hole shown.
func _edit(object: Object) -> void:
	if object is HoleData and _panel != null:
		_panel.hole = object


## Selects a hole chosen in the list of courses in the editor, so the inspector shows it too (it is renamed
## there). The panel shows it already, so the _edit() this causes changes nothing.
func _on_hole_chosen(hole: HoleData) -> void:
	EditorInterface.edit_resource(hole)


## Creating a hole or course wrote or removed files: let the FileSystem dock know.
func _on_files_changed(paths: PackedStringArray) -> void:
	for path in paths:
		EditorInterface.get_resource_filesystem().update_file(path)


## The editor's save (Ctrl+S, saving before running, saving on quit) also saves the edited holes and courses.
## The editor cannot be told a save failed: each failure is logged to the Output panel and shown in the tab,
## and the hole or course stays unsaved, so the next save tries again. When quitting, the editor closes regardless.
func _save_external_data() -> void:
	if _panel != null:
		_panel.save_all()


## Holes and courses belong to no scene, so they only count when the editor is closing (an empty `for_scene`).
## A message makes the editor ask whether to save them first. It also names those the tool cannot save.
func _get_unsaved_status(for_scene: String) -> String:
	if _panel == null or not for_scene.is_empty():
		return ""
	return _panel.unsaved_status()
