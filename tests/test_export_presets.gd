extends "res://tests/gd_test.gd"
## The course tool is a developer tool: every export preset must leave it out.

const PRESETS_PATH := "res://export_presets.cfg"
const TOOL_FILTER := "addons/course_tool/*"


func test_every_preset_excludes_the_course_tool() -> void:
	var config := ConfigFile.new()
	var error := config.load(PRESETS_PATH)
	assert_eq(error, OK, "load " + PRESETS_PATH)
	var presets: Array[String] = []
	for section in config.get_sections():
		if section.begins_with("preset.") and section.trim_prefix("preset.").is_valid_int():
			presets.append(section)
	assert_true(presets.size() > 0, "export_presets.cfg has a preset")
	for section in presets:
		var name: String = config.get_value(section, "name", section)
		var filters: PackedStringArray = []
		for filter in str(config.get_value(section, "exclude_filter", "")).split(","):
			filters.append(filter.strip_edges())
		assert_true(TOOL_FILTER in filters, "preset \"%s\" excludes %s" % [name, TOOL_FILTER])
