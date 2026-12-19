# Golf

A small turn-based golf game for mobile (portrait), built with **Godot 4.7** and **GDScript**.
Holes are tile grids. The player taps a target tile, then does a two-step swing:
first lock the direction (a sweeping beam), then the power (a moving bar).
It started as a POC; the goal is now a shippable game. Prefer changes that keep it simple and robust.
What 1.0 includes (platforms, content, progression, look) and what it leaves out is decided in `docs/vision.md`.
Check new features against it, and say so when a request goes beyond it.
Only the user decides and edits `docs/vision.md`. Agents never change it, not even in an OpenSpec change or a docs PR.
When a request, proposal or spec change conflicts with it, stop and ask the user: they either change the plan
(the OpenSpec change or the request) to fit the vision, or change `docs/vision.md` themselves first.
The game's rules are specified in `openspec/specs/` (see "Specs (OpenSpec)" below).

These instructions are shared by every coding agent (Claude Code reads them via `CLAUDE.md`, Codex reads this file).

## Commands

```bash
tools/run_tests.sh            # headless test suite; exit code 0 = all passed
tools/run_tests.sh clubs      # only tests whose "file:method" contains "clubs"
tools/issue_status.sh 61 "In review"   # move issue #61 to a column of the project board
```

`$GODOT` must point to the Godot **console** executable (on Windows `Godot_v4.7.2-stable_win64_console.exe`;
the non-console exe prints nothing). Each machine sets it for itself.

**Run the tests after every change, and before you say a task is done.** If a change affects visuals or feel,
say that it needs a check in the running game. The tests can't see what's drawn on screen.

## Workflow

Every change, however small, goes through a branch and a pull request. No exceptions.

1. Start from an up-to-date `main` and create a branch named `<type>/<short-description>`,
   using a type from the list below (e.g. `feat/wind`, `fix/water-drop`, `docs/workflow-rules`).
2. If the change adds or changes game rules, plan it as an OpenSpec change first (below).
3. Commit with Conventional Commits (below). Run the tests before each commit.
4. Push the branch and open a pull request against `main`. Never commit or push to `main` directly.
   `main` is protected: it only accepts merges from pull requests.
   GitHub Actions runs the tests on every push (`.github/workflows/tests.yml`). A PR can only merge
   once its `tests` check passes. If it fails, read the run's log (`gh run view --log-failed`) and fix it on the branch.
5. Copilot and Codex review pull requests. Address their comments with new commits on the same branch.
6. Don't merge pull requests yourself; the user merges.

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
- Scope is optional and names the area: `clubs`, `course`, `holes`, `ui`, `tests`, `tools`, `spec`.
- Description: imperative mood, lower case, no trailing period, about 72 characters max.
  E.g. `fix(course): drop ball on last dry tile before water`.
- Breaking changes (e.g. a hole format change that breaks existing files): add `!` after the type/scope
  and a `BREAKING CHANGE:` footer.
- One logical change per commit. Don't mix a refactor with a behaviour change.

### Specs (OpenSpec)

`openspec/specs/<capability>/spec.md` is the source of truth for how the game behaves: `hole-format`,
`clubs`, `aiming-and-swing`, `shot-resolution`, `scoring`, and for the developer tools that have one: `course-tool`. Each requirement has WHEN/THEN scenarios.
Exact balance values (ranges, multipliers, speeds, timings) stay in the code tables, not in specs.
Project context and artifact rules for OpenSpec are in `openspec/config.yaml`.

**Use OpenSpec** for changes a player would describe as a rule: a new mechanic, tile type or club, a change
to shots, hazards or scoring, saving progress, menu or round flow, or a rule of a specified developer tool.
**Skip it** for bug fixes that restore specified behaviour, balance tuning, visuals and feel, refactors,
tests, docs and tooling without a spec (see below). Those are a plain branch and PR.

**Developer tools** that never ship get a spec of their own when they write or decide data the game uses
(hole and course files, par, rival scores), or have rules with edge cases worth a test. The course plugin and
the AI player are such tools. Tools that only run, check or report (`tools/*.sh`, CI) don't. A tool's spec cites
the game's specs instead of repeating them, and leaves out layout and look. A tool that grows gets its spec with
the first change that adds such a rule. When it's unclear whether a tool qualifies, ask the user.

An OpenSpec change is one branch and one PR, in this order:

1. `/openspec-propose <idea>` (Codex: `$openspec-propose`) first links the change to a GitHub issue: an existing
   one that covers it, or a new one it creates (`spec` label, `area: …` labels, under its epic if it has one).
   It moves the issue to *Proposed*. Every OpenSpec change has exactly one issue, and `proposal.md` starts with `Issue: #N`.
   It then writes `openspec/changes/<name>/`:
   proposal, spec deltas, design (if needed) and tasks. Commit it as `docs(spec): propose <name>`,
   push and open the PR as a draft, with `Closes #N` in its description. Propose stops there.
   The user applies the change once they have read the proposal and agree with it.
   The tasks include updating the documentation the change affects (see "Documentation in an OpenSpec change" below).
2. `/openspec-apply-change` moves the issue to *In progress*, then implements the tasks. Commit as usual (`feat: …`, `test: …`).
   The PR now carries the implementation too, so rename it from `docs(spec): propose <name>` to a title of the type
   the change is (usually `feat`, sometimes `fix`), saying what it does, and rewrite its description to cover the
   proposal and the implementation, keeping `Closes #N`. The branch keeps its name.
   Every added or modified scenario gets a test, unless the scenario says it needs a manual check.
   Update the documentation in the same PR, with `docs: …` commits. When every task is done and the docs
   check passes, mark the PR ready for review (`gh pr ready`) and move the issue to *In review*.
   Copilot and Codex review the code while the change is still in `openspec/changes/<name>/`.
   Address their comments with new commits; corrections to the proposal, design or tasks go in that folder.
3. Archive when the user says the review is done and the PR is otherwise ready to merge, not straight
   after implementing. Before archiving, check the documentation once more against what the PR now does.
   `/openspec-archive-change` merges the deltas into `openspec/specs/` and moves the
   change to `openspec/changes/archive/`. Commit as `docs(spec): archive <name>`.
   A PR merges as a whole, so the archive only has to be in it when it merges; then the specs on `main`
   always match the code on `main`.
4. Reviews can still come in after the archive. Address them with new commits after it; never rewrite
   pushed history to keep the archive commit last. A fix that leaves the specs true (code that now
   matches them, tests, docs, the archived change's own documents) is a normal commit. A fix that makes
   a spec scenario wrong also corrects that scenario in `openspec/specs/`, in the same commit.
   A new or changed rule that the archived change did not plan is a new OpenSpec change, in its own PR.

#### Documentation in an OpenSpec change

An OpenSpec change is not done until the documentation matches it. Its PR updates every file that the change
makes wrong or incomplete, so that `main` never has docs that describe the game as it was:

- `README.md`: the game's description (how to play, what's in it) and the development setup.
- `todo.md`: tick a milestone line (`- [x]`) when the change finishes its last open work, and fix its wording or
  epic numbers if the change alters them.
- `docs/`: everything in it, except `docs/vision.md`. Never edit the vision. If the change conflicts with it,
  stop before proposing or implementing that part and ask the user, who decides whether the change or the vision
  gives way (see the top of this file).
- `AGENTS.md`: the layout table, commands, conventions, gotchas and review rules, when the change adds,
  moves or renames files or changes how the project works. Shared agent instructions go here, not in `CLAUDE.md`.

If none of them needs a change, say so in the PR description. The same applies to plain PRs, but an OpenSpec
change is where it is most often missed, because the rules move and the docs that describe them do not.

`/openspec-explore` is for thinking an idea through before proposing. Run `openspec validate --all --strict`
after editing specs (without `--all` it validates nothing outside an interactive terminal).
The skills in `.claude/skills/` and `.agents/skills/` are generated by `openspec init`/`openspec update`.
Don't edit them by hand.

## Layout

| Path | What |
|---|---|
| `main.tscn` | The only scene: `Main` (game.gd) → `CourseView` (Node2D) + `UI` CanvasLayer HUD |
| `scripts/game.gd` | State machine (`AIM → SWING_DIRECTION → SWING_POWER → FLIGHT → DONE`), input, flight animation, HUD updates. No rules of its own: shots go through `Variants`. Adds the dev menu when `dev_tools` is on (debug builds) |
| `scripts/dev_menu.gd` | Dev menu, debug builds only (#106): a bar at the top that opens it; switches variants, replays or skips holes, restarts on a course. Only reports choices; the game acts on them |
| `scripts/course_view.gd` | Draws everything in `_draw()` (no sprites yet), tiles and grid lines through `TileDrawing`; emits `tile_tapped(cell)` |
| `scripts/tile_drawing.gd` | Static tile drawing (fill, decorations, grid lines) shared by the course view and the course tool |
| `scripts/clubs.gd` | Static club tables: range, per-lie distance multipliers, swing speed, club suggestion |
| `scripts/shot_rules.gd` | Static shot rules: valid targets, tiles crossed, trees, cup, water drop, out of bounds (`ShotRules.resolve` → `Result`) |
| `scripts/variants.gd` | Swing variants for the developer to try out (#106): cup size, club speed, roll, scatter. At the defaults it plays exactly as `ShotRules` and `Clubs`. Not a rule of the game: the specs don't describe it. Also makes the stretched test course |
| `scripts/swing.gd` | Static swing motion: beam sweep and power bar |
| `scripts/scoring.gd` | Static scoring: score names, round score against par, Out/In totals |
| `scripts/hole_check.gd` | Static hole checks: everything that breaks the hole format (`HoleCheck.problems`), shared by the course tests and the course tool |
| `scripts/tile_kind.gd` | Tile type enum, map characters, colours, display names |
| `scripts/hole_data.gd` / `course_data.gd` / `course_list.gd` | Resources: one hole (grid + par) / a named course, its holes in order / the courses in playing order |
| `holes/hole_NN.tres` | Hole data. Each `courses/course_NN.tres` lists its holes in order |
| `courses/course_list.tres` | The courses in playing order; the game starts on the first |
| `ui/theme.tres` | Global UI theme (set in project settings) |
| `addons/course_tool/` | Course tool, an editor plugin that never ships: `plugin.cfg`, `plugin.gd` (the Course tab, wiring only, plus the editor's save and quit hooks; hands the editor's undo history to the panel, loads the course list when the tab first opens), `hole_panel.gd` (the tab: the list of courses, then palette, par, the hole checks (`HoleCheck.problems`) and Save left of the view, resize buttons around the grid; makes every edit of holes and courses as an undo step, creates holes and courses, tracks what is unsaved and saves it), `course_tree.gd` (the list of courses with its name field and buttons; only shows and asks, the panel edits), `course_edit.gd` (static rules for courses: new file names, the blank new hole, order, drafts), `hole_view.gd` (view of the selected hole, tiles drawn with `TileDrawing`; painting with the mouse, reporting each finished stroke), `hole_edit.gd` (static editing rules on rows: paint, stroke line, add and remove rows and columns) |
| `tests/` | `run_tests.gd` (runner), `gd_test.gd` (assertion base), `course_tool_project.gd` (base for suites that edit courses: a small project under `user://`), `test_*.gd` suites (`test_export_presets.gd` checks that every export preset leaves out the course tool and sets no version of its own) |
| `tools/` | `run_tests.sh` (test runner), `issue_status.sh` (moves an issue on the project board) |
| `openspec/` | `specs/` (current rules), `changes/` (planned changes; `archive/` for done ones), `config.yaml` |
| `.github/workflows/tests.yml` | CI: installs Godot on Linux and runs `tools/run_tests.sh` on every push |
| `.github/copilot-instructions.md` | What Copilot's pull request reviews read: the review rules it most needs, in step with "Code Review Rules" below |
| `docs/vision.md` | Game brief: audience, 1.0 scope, what is left out, open questions |
| `SECURITY.md` | How to report a vulnerability (privately, through GitHub), supported versions and scope |
| `.claude/skills/`, `.agents/skills/` | OpenSpec skills for Claude Code and Codex (generated) |

## Hole files

The rules for holes are in `openspec/specs/hole-format/spec.md` and are checked by `HoleCheck.problems` (`scripts/hole_check.gd`).
`tests/test_courses.gd` runs those checks on every hole of every course; `tests/test_hole_check.gd` tests the checks themselves.
In code, `HoleData.rows` is a `PackedStringArray`, one string per row, top to bottom: `rows[y][x]`,
with characters mapped by `TileKind.CHAR_TO_TYPE`. Existing holes are 10 wide and 12, 16 or 22 tall.
The grid edge is the course boundary, so holes need no border of `X` tiles; `X` may still be used anywhere in a hole.
Hole `.tres` files are plain text and may be edited by hand. Selecting one in the editor shows it in the Course tab
(the course tool), which paints tiles, resizes the grid, sets par, lists the hole's problems as you edit and saves the file. Every finished hole file states its `par`: its default, 0,
fails the course check, so the editor only leaves it out of a hole that has no par yet.

Add holes and courses with the Course tab: "New hole" and "New course…" write the next `holes/hole_NN.tres` and
`courses/course_NN.tres` and list them. A new hole is blank, so the course tests fail until it is drawn.
By hand works too: create the hole file and add it to its course, `courses/course_NN.tres` (an `ext_resource` entry
plus the `holes` array), or create the course file and add it to `courses/course_list.tres` (an `ext_resource`
entry plus the `courses` array). The course tests fail for a course file that is not in the list.
A hole is on at most one course, and once on it; the course tests name one that is not. A hole file on no course is a
draft: allowed, but neither played nor checked.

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
- CI pins the Godot version and its checksum in `.github/workflows/tests.yml`. When the project moves to a new
  Godot version, update both there, from the release's `SHA512-SUMS.txt`.
- `project.godot` and `.tscn` files are editor-owned. Small, careful text edits are fine, but match Godot's format exactly. Never touch `.godot/`, which is a generated cache.
- `class_name` types, `.gd.uid` files and imported assets only exist after a Godot import. `tools/run_tests.sh`
  imports first when needed: on a fresh clone, after files (or `.gdignore` markers) were added, removed or
  renamed, after a script's `class_name`/`extends` line changed, or after something else rewrote the class cache,
  such as the editor on another branch. That run takes a few seconds longer. Afterwards, commit the new `.gd.uid` files.
  Changing an asset without renaming it isn't detected; run `"$GODOT" --headless --path . --import` yourself then.
- Rules live in static functions (`clubs.gd`, `shot_rules.gd`, `swing.gd`, `scoring.gd`, `hole_check.gd`) and are tested directly.
  Keep new rule logic there, not in `game.gd`. `tests/test_main_scene.gd` drives the scene only for flow
  (input, state changes, HUD text).
- Tests run as a debug build, so the main scene adds the dev menu and the stretched test course. Tests of the round
  itself set `dev_tools = false` before adding the scene, to play as a release build; `tests/test_dev_menu.gd`
  covers the dev menu. Anything that only debug builds should have goes behind `dev_tools` (`OS.is_debug_build()`),
  never into `main.tscn`.
- Enabled editor plugins also run during headless editor runs: the import in `tools/run_tests.sh` and CI, and exports.
  So the course tool's `_enter_tree` only builds its UI: no file access, saving or playing there. It loads the courses
  when the Course tab is first shown.
  The test run itself (`-s res://tests/run_tests.gd`) doesn't load editor plugins.
- `ResourceSaver.save` does not give a new resource its path, not even with `FLAG_CHANGE_PATH`. Call `take_over_path`
  afterwards, or a file saved next that uses the resource embeds it instead of referring to it.
- Every export preset must exclude `addons/course_tool/*`, including the web preset when it is added.
  `tests/test_export_presets.gd` checks it.
- In tests, every engine or script error logged during a test fails that test. Don't "fix" a failure by hiding the error.

## Planned work (issues and `todo.md`)

The work for 1.0 is broken down in GitHub issues (`gh issue list`), grouped into milestones that follow the brief:
Course tool (done), Game mechanics, Foundations, Look and sound, Content, App extras, Release.
`todo.md` lists them in the order they are planned.

- An `epic` issue is a big feature. Its sub-issues are about one pull request each.
- `spec` marks work that changes rules, so it needs an OpenSpec change first. `question` marks an open decision;
  only the user decides it, then updates `docs/vision.md` themselves. `idea` is a raw idea, not planned yet.
  `area: …` labels name the part of the game.
- A pull request for an issue says `Closes #N` in its description.
- Create, close or relabel issues only when the user asks or agrees. Suggest new ones in chat.
  The one exception: `/openspec-propose` creates the change's issue when no existing issue covers it.

Every issue is on the [project board](https://github.com/users/masiw/projects/6/views/1). Its columns are
Backlog, Proposed, Ready, In progress, In review and Done. GitHub's own project workflows add new issues
(to Backlog) and move an issue to Done when it closes or its PR merges.
Agents make the moves in between with `tools/issue_status.sh <N> "<column>"`, which needs `gh` with the
`project` scope (`gh auth refresh -h github.com -s project`):

- *Proposed* when an OpenSpec change for it is proposed. It waits there for the user to read the proposal.
- *In progress* when work on the issue starts on a branch: implementing a plain change, or applying an OpenSpec change.
- *In review* when every task is done and the PR is ready for review. It stays there while review comments are addressed.
- Backlog and Ready are the user's: agents don't move issues into them, and move them out only to start work.
  Agents never move an issue to Done; closing it does.

`todo.md` is the compressed overview: one line per milestone, a few words, with its epic numbers.
Tick a line (`- [x]`) when its milestone is done. Don't put brainstorming or a detailed breakdown in it.

## Versions

The version is `config/version` in `project.godot` and nowhere else: the game shows it at the bottom, and export
presets leave their version name empty so Godot uses it (`tests/test_export_presets.gd` checks it).

- `0.x.0` is a step worth giving to testers, usually a finished milestone; `0.x.1` fixes that build.
  `1.0.0` is the first version the user calls ready for release; everything before it is a pre-release.
- Only the user decides when there is a new version. A small PR changes the number (`build: release 0.2.0`).
  After it is merged, and when the user asks, tag and release that merge commit:
  `gh release create v0.2.0 --target <commit> --title "v0.2.0" --generate-notes --prerelease`.
- Prototypes on throwaway branches get no version.
- Android's `version/code` in `export_presets.cfg` is a separate whole number. It goes up with every upload to Google Play.

## Writing tests

Add `tests/test_<area>.gd` with `extends "res://tests/gd_test.gd"` and `func test_<name>() -> void:` methods.
Each method runs on a fresh instance. Assertions: `assert_true/false`, `assert_eq/ne` (type-strict), `assert_almost`, `fail`.
`add_node(node)` adds a node to the tree (so `_ready` runs) and frees it after the test.

Tests that need frames to pass (tweens, timers, animations) use `await wait_until(condition, timeout)`,
which runs frames until the condition holds and returns false if `timeout` seconds of game time pass first:
`assert_true(await wait_until(func() -> bool: return main.state == main.State.AIM), "ball landed")`.
Never await a signal directly: if it doesn't fire, the run hangs instead of failing.
Tests run with `--fixed-fps 60`, so game time passes without waiting for real time and waiting costs little.
For a shot through the scene, `_shoot()` in `tests/test_main_scene.gd` hits exactly at a target.

## Code Review Rules

Reviewers (Copilot and Codex on pull requests, or any agent asked to review) apply these on top of general correctness.
Copilot reads `.github/copilot-instructions.md`, which repeats the rules it most needs; keep the two in step.

### Gameplay correctness
- Behaviour must match `openspec/specs/`. A PR that changes a rule needs an OpenSpec change with spec deltas;
  flag rule changes without one, and code that contradicts a spec scenario.
- Check shot resolution for off-by-one and edge cases: shots leaving the grid, landing exactly on the cup, trees on the first tile, water with no dry tile before it.
- Distances and positions stay in tile units outside `CourseView`; flag pixel maths in game logic.

### Data and tables
- A new tile type or club must be added to every table keyed by it (`CHAR_TO_TYPE`, `COLORS`, `NAMES`, `LIE_DISTANCE`, `NAMES`/`RANGE` in `clubs.gd`).
- Holes on a course must follow `openspec/specs/hole-format/spec.md` by the time the PR merges (the course tests check it).
  A new hole file must also be listed in a `courses/course_NN.tres`, unless it is meant as a draft, and a new course file
  in `courses/course_list.tres`. No hole is on two courses, or twice on one.

### Work in progress
- Broken game data during design is part of the workflow, not a defect. The course tool may create and save holes and
  courses that break the hole-format rules. A new hole starts blank on purpose (no tee, no cup, par 0), so the designer
  starts from an empty grid and nothing suggests where things should go.
- The guard is the course tests: CI blocks a merge to `main` while any hole on a course breaks a rule, so broken data
  never ships. Don't flag plans or code that allow broken intermediate states, and don't suggest starter templates,
  pre-filled content or blocked saves to avoid them.
- Flag only what would let broken data reach `main` or a build: weakened course checks, data the tests don't cover, or
  an export that bypasses them.

### Workflow
- Flag commit messages or a PR title that don't follow Conventional Commits, or a type that doesn't match the change.
- Flag an OpenSpec change without an issue: its `proposal.md` must start with `Issue: #N`, and the PR description
  must say `Closes #N` for the same issue.

### Specs
- Spec deltas must match what the code does. Flag scenarios that are vague, untestable or contradict another spec.
- A PR may carry only an OpenSpec proposal and no code yet. Review it as a plan: flag contradictions between specs,
  scenarios that cannot be tested, and gaps that would make the implementation wrong. Decisions the proposal states as
  made by the maintainer are not defects; question them only when they break a spec or `docs/vision.md`.
- Every added or modified scenario needs a test, unless it says it needs a manual check.
- Specs state behaviour, not implementation: flag class or function names and exact balance values in specs.

### Documentation
- A PR that changes rules, flow, files or setup must update the docs that describe them: `README.md`, `todo.md`,
  `docs/` and `AGENTS.md`. Flag docs the PR leaves out of date, and a ticked `todo.md` line whose milestone
  still has open work.
- Flag any edit to `docs/vision.md` that the user didn't make themselves, and changes that contradict it.

### Tests
- Logic changes need a test, or an existing test updated to match. Flag tests that were weakened or deleted to make a change pass.
- Flag anything that hides logged errors in tests.
- Flag changes that weaken the CI workflow: skipped or filtered tests, `continue-on-error`, path filters, or a renamed
  `tests` job (the ruleset requires that name).

### Godot project hygiene
- A new or renamed `.gd` file needs its `.gd.uid` file committed with it. Flag `.godot/` contents or build outputs in the diff.
- Flag hand edits to `project.godot`, `.tscn` or `export_presets.cfg` that break Godot's format, or that change settings the PR doesn't mention (renderer, orientation, stretch, package name, signing).
- Flag untyped GDScript (missing `:=`, types or return types) in new code.

### Security
- Flag secrets in the diff: keystores (`*.keystore`, `*.jks`), passwords, API keys or tokens, including in
  `export_presets.cfg`. Godot keeps export passwords in `.godot/export_credentials.cfg`, which is never committed.
- CI must keep `permissions: contents: read` unless the PR explains why it needs more. Flag `pull_request_target`,
  `${{ github.event.* }}` values used directly in `run:` scripts, actions not from `actions/*` that aren't pinned
  to a full commit SHA, and downloads that skip a checksum check.
- The game only reads its own bundled files today. Code that reads anything else (save files in `user://`,
  shared or downloaded holes) must treat it as untrusted: check its size and values before use, and never load it
  as a Godot resource or scene (`load`, `ResourceLoader`), since those can run scripts. Use plain data such as JSON.
- Flag new network access (`HTTPRequest`, sockets), new Android permissions, or third-party SDKs (ads, analytics)
  that no OpenSpec change asks for.

### Mobile
- UI must work in 1080×1920 portrait and with touch only (no hover, no keyboard-only input).
- Flag work in `_process` or `_draw` that grows badly with grid size, such as allocations or loops added per frame.
