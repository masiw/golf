Issue: #25

# Proposal

## Why

Holes and courses are made by hand-editing `.tres` files today. The course design tool in `docs/vision.md` should
replace that. Before it can paint tiles or manage courses, it needs a home in the Godot editor, and a spike on #25
showed three problems that must be solved first:
- The hole data can't be used by editor code as it is: methods on a loaded hole fail, so the hole checks would
  quietly report a broken hole as valid.
- An editor plugin also runs during the headless import that the tests and CI do.
- The plugin must stay out of every exported build.

This change sets up the tool and proves that groundwork with a read-only view of a hole. Editing comes in later
changes.

## What Changes

- A new editor plugin, the course tool, adds a "Course" tab next to 2D, 3D and Script in the Godot editor.
- Selecting or opening a hole file shows that hole in the tab, read-only: its name, its size and its grid in tile
  colours.
- Selecting anything that isn't a hole keeps the last hole shown.
- When the hole changes elsewhere (in the inspector, or its file is reloaded), the view updates.
- A broken hole (rows of different widths, unknown characters, no rows) is still shown as far as possible, without
  errors, so it can be found and fixed.
- The course tool is left out of every export preset, so it never ships with the game.
- The project enables the plugin, so it is there when the project opens.
- The hole and course data scripts work inside the editor, so editor code can read a hole the same way the game does.

## Out of scope

- Painting tiles, resizing the grid, setting par and saving (#26).
- Showing the hole-format checks in the tab (#27).
- Creating holes and courses, a course list in the tab, ordering holes (#28).
- Test-playing a hole from the tab (#29). The spike found that passing the hole through the editor's run arguments
  doesn't work; #29 settles how it passes the hole instead.
- The AI player for balancing (#62).
- A web export preset. It doesn't exist yet; when it is added (Release milestone), it must leave the course tool out
  too, which this change's test then checks.

## Capabilities

### New Capabilities

- `course-tool`: the developer's course design tool in the Godot editor: that it never ships, how it shows a hole,
  and, in later changes, how it edits holes and courses.

### Modified Capabilities

None. The hole format and the game's rules don't change.

## Impact

- New `addons/course_tool/`: the plugin, its tab and the hole view, with their `.gd.uid` files.
- `scripts/hole_data.gd`, `scripts/course_data.gd`: become usable in the editor (`@tool`). `hole_data.gd` also reports
  changes to its name, par and rows. Nothing changes for the game.
- `project.godot`: an `[editor_plugins]` section that enables the plugin.
- `export_presets.cfg`: the Android preset also excludes `addons/course_tool/*`.
- New tests for the hole view and for the export presets.
- Documentation:
  - `README.md`: the development section mentions the Course tab.
  - `AGENTS.md`: the layout table gets `addons/course_tool/`. A gotcha says that editor plugins also run during
    headless import and export, and that the tool must be excluded from every export preset.
  - `todo.md`: no change. The course tool milestone still has #26 to #29 open.
  - `docs/`: no change.
- Fits `docs/vision.md`: its "Course design tool" section asks for a Godot editor plugin for the developer that is
  never exported with the game. This change is the first step of it.
