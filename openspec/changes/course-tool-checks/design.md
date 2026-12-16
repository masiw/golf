# Design

## Context

`HoleCheck.problems(hole)` (`scripts/hole_check.gd`) returns every hole-format problem of a hole as readable strings,
in a fixed order, and is safe on broken holes: it skips the cup check when rows have different widths and stops after
"has no rows". The course tests use it, and its doc comment already names the course tool as its second user.

`hole_panel.gd` brings its controls in line with the hole in `_refresh()`. That runs when a hole is shown, on the
hole's `changed` signal (inspector, reload, undo and redo of `rows` and `par`), on every cell a stroke paints (the
view's `edited` signal, through `_mark_unsaved`), and after each resize, par choice and save. So anything filled in
`_refresh()` follows every change the spec lists, without new wiring.

## Goals / Non-Goals

**Goals:**
- One source for the rules: the tool shows what `HoleCheck.problems` returns, unchanged, so the tool and the tests
  cannot disagree.
- A rule for what may be checked, for later requests: see the first decision.

**Non-Goals:**
- Changing `HoleCheck`'s messages or making it return positions for cell markers.

## Decisions

### Only deterministic checks that are easy to verify

The checks the tool shows are the hole-format rules and nothing more: a tee, exactly one cup, green next to the cup,
rows of equal width, known characters, par 3 to 5. Each has one clear answer from the grid and par, and is cheap to
compute and to test. Checks about whether a hole can be played well or at all (a cup walled in by trees, water wider
than the longest shot, a sensible size) depend on clubs, lies and judgement. They are left to playtesting and the AI
player (#62). A later request for a new check should pass this test first. If it does, it belongs in `hole-format` and
`HoleCheck`, so the course tests and the tool get it together, never in the tool alone.

### A "Checks" section in the sidebar, one Label

Between the Par section and Save, under a separator: a heading Label and one wrapping Label (`check_label`) with one
problem per line, in `HoleCheck`'s order and words. With no problems it reads "Passes the checks", in the default font
colour; with problems the text uses the same red as `save_message`, and the heading counts them ("Checks: 2
problems"). With no hole shown, both are empty.

Alternatives: an `ItemList` or one Label per problem. They would make no difference for a list this short (at most one
line per row plus five), and a single Label is what `save_message` already does. Placing the list near Save, rather
than over the grid, keeps the board free for the resize bars.

### Filled in `_refresh()`, only when the text changes

`_refresh()` computes `HoleCheck.problems(hole)` and sets the Label's text if it differs. A hole is at most a few
hundred cells, so running the check once per painted cell is negligible. Skipping an unchanged text avoids relayouts
of the sidebar while a stroke paints.

### Save is not blocked

`save()` and `can_save()` stay as they are. See proposal.md (What Changes).

## Risks / Trade-offs

- [`HoleCheck`'s messages are written for test output, such as "2 cups (H), expected 1"] → They are short and name
  the tile character the developer paints, which suits a developer tool. Rewording them is a separate change, and it
  would change the course tests' output too.
- [A hole with many unknown characters gives a long list, one line per unknown cell] → The Label wraps, and the
  sidebar scrolls vertically, so the list never pushes Save out of reach or makes the tab taller than the editor.
  It only happens to a hole pasted in badly, which is the case the list is there to show.
