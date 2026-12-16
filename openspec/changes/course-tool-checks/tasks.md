# Tasks

## 1. Checks in the panel

- [x] 1.1 In `addons/course_tool/hole_panel.gd`, add the "Checks" section between Par and Save (a heading Label `check_heading` and a wrapping Label `check_label`), filled in `_refresh()` from `HoleCheck.problems(hole)` as design.md describes: one problem per line in its order and words, "Passes the checks" when there are none, both empty with no hole, the text set only when it changes. Update the class doc comment. Verify with the tests of 1.2
- [x] 1.2 Extend `tests/test_course_tool_panel.gd` with one test per scenario of "Showing the hole's problems": "Valid hole", "Broken hole" (no tee, two cups, par 0), "Same problems as the course check" (a set of broken holes covering every rule, including no rows and rows of different widths, plus every hole of every course in the course list, each compared with `HoleCheck.problems`), "Painting fixes a problem" (pressed and moved, checked before the release), "Undo brings a problem back" (through the panel's own `UndoRedo`), "Resizing and par change the problems", "Hole changed elsewhere" (set `rows` on the shown hole directly) and "Saving a broken hole" (save to a `user://` path, the problems still shown). Check that the existing panel tests, including the "Broken holes can be shown" ones in `tests/test_course_tool_view.gd`, still pass. Verify with `tools/run_tests.sh course_tool`

## 2. Documentation

- [x] 2.1 Update `README.md`'s Course tool line (the tab lists the hole's hole-format problems as you edit, the same checks as the course tests, and saving still works for a broken hole) and the `addons/course_tool/` row of `AGENTS.md`'s layout table (`hole_panel.gd` also shows the hole checks), and the `scripts/hole_check.gd` row if its wording no longer fits. Confirm `todo.md` stays unticked (#28 and #29 are open) and `docs/` needs no change (only `docs/vision.md`, never edited), and say so in the PR description. Verify by reading the changed lines against the spec delta

## 3. Final check

- [x] 3.1 Run `openspec validate --all --strict` and `tools/run_tests.sh`, and verify both pass
- [ ] 3.2 Manual check in the editor ("Problems in the editor"), on a copy of a hole: the Checks section shows "Passes the checks"; paint over the tee, the cup and the green next to it, add a cup elsewhere, set the par from the inspector to 0, and see each problem appear at once and go away when fixed or undone; the text wraps in the sidebar and no error is logged. Restore the hole afterwards
- [ ] 3.3 Manual check that the game is unchanged: play the first hole once

## Workflow follow-up

- Archive the change once the user says the review is done (`/openspec-archive-change`).
