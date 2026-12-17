extends "res://tests/gd_test.gd"
## Every export preset must leave out the course tool, which is a developer tool, and take the version from the
## project settings instead of setting its own.

const PRESETS_PATH := "res://export_presets.cfg"
const TOOL_FILTER := "addons/course_tool/*"


func test_every_preset_excludes_the_course_tool() -> void:
	var config := _load_presets()
	for section in _preset_sections(config):
		var filters: PackedStringArray = []
		for filter in str(config.get_value(section, "exclude_filter", "")).split(","):
			filters.append(filter.strip_edges())
		assert_true(TOOL_FILTER in filters, "preset \"%s\" excludes %s" % [_preset_name(config, section), TOOL_FILTER])


func test_project_has_a_version() -> void:
	var version := str(ProjectSettings.get_setting("application/config/version", ""))
	var pattern := RegEx.create_from_string("^\\d+\\.\\d+\\.\\d+$")
	assert_true(pattern.search(version) != null, "version \"%s\" looks like 1.2.3" % version)


# Godot uses the project's version when a preset's version name is empty.
func test_no_preset_sets_its_own_version() -> void:
	var config := _load_presets()
	for section in _preset_sections(config):
		assert_eq(str(config.get_value(section + ".options", "version/name", "")), "",
				"version name of preset \"%s\"" % _preset_name(config, section))


func _load_presets() -> ConfigFile:
	var config := ConfigFile.new()
	assert_eq(config.load(PRESETS_PATH), OK, "load " + PRESETS_PATH)
	return config


func _preset_sections(config: ConfigFile) -> Array[String]:
	var presets: Array[String] = []
	for section in config.get_sections():
		if section.begins_with("preset.") and section.trim_prefix("preset.").is_valid_int():
			presets.append(section)
	assert_true(presets.size() > 0, "export_presets.cfg has a preset")
	return presets


func _preset_name(config: ConfigFile, section: String) -> String:
	return config.get_value(section, "name", section)
