# Golf

A small turn-based golf game for mobile (portrait), built with **Godot 4.7** and **GDScript**.
Holes are tile grids. The player taps a target tile, then does a two-step swing:
first lock the direction (a sweeping beam), then the power (a moving bar).
It started as a POC; the goal is now a shippable game. Prefer changes that keep it simple and robust.

These instructions are shared by every coding agent (Claude Code reads them via `CLAUDE.md`, Codex reads this file).

## Commands

```bash
tools/run_tests.sh            # headless test suite; exit code 0 = all passed
tools/run_tests.sh clubs      # only tests whose "file:method" contains "clubs"
```

`$GODOT` must point to the Godot **console** executable (on Windows `Godot_v4.7.2-stable_win64_console.exe`;
the non-console exe prints nothing). Each machine sets it for itself.

**Run the tests after every change, and before you say a task is done.** If a change affects visuals or feel,
say that it needs a check in the running game. The tests can't see what's drawn on screen.

## Workflow

Every change, however small, goes through a branch and a pull request. No exceptions.

1. Start from an up-to-date `main` and create a branch named `<type>/<short-description>`,
   using a type from the list below (e.g. `feat/wind`, `fix/water-drop`, `docs/workflow-rules`).
2. Commit with Conventional Commits (below). Run the tests before each commit.
3. Push the branch and open a pull request against `main`. Never commit or push to `main` directly.
   `main` is protected: it only accepts merges from pull requests.
4. Copilot and Codex review pull requests. Address their comments with new commits on the same branch.
5. Don't merge pull requests yourself; the user merges.

Keep PRs small and focused on one thing. The PR title follows the same Conventional Commits format,
and the description says what changed and how it was tested.

### Conventional Commits

Every commit message follows [Conventional Commits](https://www.conventionalcommits.org/):

```
<type>(<optional scope>): <description>

<optional body: what and why>

<optional footer(s)>
```

- Types: `feat` (gameplay or user-facing feature), `fix` (bug fix), `test` (tests only), `refactor`
  (no behaviour change), `perf`, `docs`, `style` (formatting only), `build` (export, project settings),
  `ci`, `chore` (tooling, housekeeping).
- Scope is optional and names the area: `clubs`, `course`, `holes`, `ui`, `tests`, `tools`.
- Description: imperative mood, lower case, no trailing period, about 72 characters max.
  E.g. `fix(course): drop ball on last dry tile before water`.
- Breaking changes (e.g. a hole format change that breaks existing files): add `!` after the type/scope
  and a `BREAKING CHANGE:` footer.
- One logical change per commit. Don't mix a refactor with a behaviour change.

## Layout

| Path | What |
|---|---|
| `main.tscn` | The only scene: `Main` (game.gd) → `CourseView` (Node2D) + `UI` CanvasLayer HUD |
| `scripts/game.gd` | Game flow and state machine (`AIM → SWING_DIRECTION → SWING_POWER → FLIGHT → DONE`), shot resolution, scoring, HUD updates |
| `scripts/course_view.gd` | Draws everything in `_draw()` (no sprites yet); emits `tile_tapped(cell)` |
| `scripts/clubs.gd` | Static club tables: range, per-lie distance multipliers, swing speed, club suggestion |
| `scripts/tile_kind.gd` | Tile type enum, map characters, colours, display names |
| `scripts/hole_data.gd` / `course_data.gd` | Resources: one hole (grid + par) / ordered list of holes |
| `holes/hole_NN.tres` | Hole data. `courses/main_course.tres` lists them in order |
| `ui/theme.tres` | Global UI theme (set in project settings) |
| `tests/` | `run_tests.gd` (runner), `gd_test.gd` (assertion base), `test_*.gd` suites |

## Hole format

`HoleData.rows` is a `PackedStringArray`, one string per row, top to bottom; `rows[y][x]`.
Characters (`TileKind.CHAR_TO_TYPE`): `X` out of bounds, `E` tee, `F` fairway, `R` rough, `D` deep rough,
`C` fringe, `G` green, `H` hole (cup), `B` bunker, `W` water, `T` trees.

Rules (checked by `tests/test_courses.gd`): all rows the same width, only known characters, border is all `X`,
at least one `E`, exactly one `H` and it sits next to `G`, par 3–5. Existing holes are 12 wide × 18 tall.
Hole `.tres` files are plain text and may be edited by hand. To add a hole, create the file and add it
to `courses/main_course.tres` (an `ext_resource` entry plus the `holes` array).

## Game rules (as implemented)

- Distances are in tiles, measured centre to centre. A club's reach = `Clubs.RANGE[club] * LIE_DISTANCE[lie][club]`. A multiplier of 0 means the club can't be used from that lie.
- The putter only works on the green and fringe, and nothing else works on the green.
- The ball flies in a straight line. Trees stop it on the last tile before them.
- Water: +1 stroke, drop on the last playable tile the ball crossed before it reached the water.
- Out of bounds (including off the grid): +1 stroke, replay from the previous spot.
- Rough, deep rough and bunker make the swing faster (`LIE_SWING_SPEED`), which makes it harder.

## Conventions

- GDScript with **static typing everywhere** (`:=`, typed arrays, return types). Tabs for indentation.
- `class_name` for shared types; `##` doc comments on classes and non-obvious members; `_private` names.
- Balance data lives in `const` tables (`clubs.gd`, `tile_kind.gd`), not scattered literals. When you add a tile type or club, update every table keyed by it. The tests check that the tables cover every type and club.
- Positions in `CourseView` and the game logic are in **tile units** (a tile's centre is `cell + 0.5`). Only `CourseView` converts to pixels.
- UI nodes are reached through `%UniqueName` and set up in `main.tscn`.
- Design viewport is 1080×1920 portrait, `canvas_items` stretch with `expand`. Touch input (mouse emulates touch).
- Renderer: Mobile; physics: Jolt (unused so far). Android export preset in `export_presets.cfg`.

## Gotchas

- Commit each `*.gd.uid` file with its script. Godot uses them to reference scripts by UID.
- `project.godot` and `.tscn` files are editor-owned. Small, careful text edits are fine, but match Godot's format exactly. Never touch `.godot/`, which is a generated cache.
- On a fresh clone, `class_name` types only exist after an import. `tools/run_tests.sh` imports first if the cache is missing.
- `game.gd` mixes rules and UI. To test rule logic, prefer pulling pure functions out (as in `clubs.gd`) over driving the scene.
- In tests, every engine or script error logged during a test fails that test. Don't "fix" a failure by hiding the error.

## Next steps (`todo.md`)

Planned work is tracked in `todo.md`. It will later move to GitHub Projects, so don't build process around it.

- One line per item, a few words, no explanations: `- [ ] Add CI workflow`.
- Tick an item (`- [x]`) once its work is done and the tests pass. Remove ticked items when the list gets long.
- Add an item only when the user asks or agrees. Suggest new ones in chat rather than writing them in.

## Writing tests

Add `tests/test_<area>.gd` with `extends "res://tests/gd_test.gd"` and `func test_<name>() -> void:` methods.
Each method runs on a fresh instance. Assertions: `assert_true/false`, `assert_eq/ne` (type-strict), `assert_almost`, `fail`.
`add_node(node)` adds a node to the tree (so `_ready` runs) and frees it after the test.

## Code Review Rules

Reviewers (Codex on pull requests, or any agent asked to review) apply these on top of general correctness.

### Gameplay correctness
- A rule change must match "Game rules" above, or update that section in the same PR.
- Check shot resolution for off-by-one and edge cases: shots leaving the grid, landing exactly on the cup, trees on the first tile, water with no dry tile before it.
- Distances and positions stay in tile units outside `CourseView`; flag pixel maths in game logic.

### Data and tables
- A new tile type or club must be added to every table keyed by it (`CHAR_TO_TYPE`, `COLORS`, `NAMES`, `LIE_DISTANCE`, `NAMES`/`RANGE` in `clubs.gd`).
- Hole edits must follow "Hole format". A new hole file must also be listed in `courses/main_course.tres`.

### Workflow
- Flag commit messages or a PR title that don't follow Conventional Commits, or a type that doesn't match the change.

### Tests
- Logic changes need a test, or an existing test updated to match. Flag tests that were weakened or deleted to make a change pass.
- Flag anything that hides logged errors in tests.

### Godot project hygiene
- A new or renamed `.gd` file needs its `.gd.uid` file committed with it. Flag `.godot/` contents or build outputs in the diff.
- Flag hand edits to `project.godot`, `.tscn` or `export_presets.cfg` that break Godot's format, or that change settings the PR doesn't mention (renderer, orientation, stretch, package name, signing).
- Flag untyped GDScript (missing `:=`, types or return types) in new code.

### Mobile
- UI must work in 1080×1920 portrait and with touch only (no hover, no keyboard-only input).
- Flag work in `_process` or `_draw` that grows badly with grid size, such as allocations or loops added per frame.
