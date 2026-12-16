# Design

## Context

The Course tab (`hole_panel.gd`, `hole_view.gd`) edits a `HoleData` by assigning its `rows` and `par`. `HoleData` emits
`changed` on every assignment, and the view and panel follow `changed`, so any change to those properties, wherever it
comes from, is drawn at once. The panel tracks unsaved holes in its own `_unsaved` list; the plugin's
`_save_external_data` and `_get_unsaved_status` hand the editor's save and quit to it.

The view paints while the button is held: every mouse event that reaches a new cell assigns `rows` and emits `edited`,
which marks the hole unsaved. A stroke has no recorded start or end today.

What Godot 4.7.2 does with undo (read in its source, `editor/editor_undo_redo_manager.cpp`, `core/object/undo_redo.cpp`,
`editor/editor_node.cpp`):

- `EditorPlugin.get_undo_redo()` gives the `EditorUndoRedoManager`. It keeps a global history and one per scene, and
  picks the history from the first object of an action: a resource that is a file of its own, or a sub-resource of a
  file that is not a scene, goes to the global history; a resource with no path goes to the history of the scene open
  at the time. A different history for a later object of the same action logs "UndoRedo history mismatch".
- The editor's undo (Ctrl+Z, in any main screen) undoes the newest action of the global history and the open scene's
  history. It refuses while a mouse button is held.
- `create_action(..., mark_unsaved = false)` makes an action that does not make its history unsaved, with one
  exception: committing any action after undoing past the editor's last save (see Risks). Otherwise any
  action in the global history makes the editor show `(*)` in its title and ask "Save modified resources before
  closing?" until the editor itself saves. That question comes before the plugins' `_get_unsaved_status`, so it
  would hide the tool's own message.
- Every do and undo step on a resource sets its internal edited flag, and the editor's save writes every edited
  resource with a `res://` path. Scripts cannot read that flag.
- The test run (`-s res://tests/run_tests.gd`) has no editor, so there is no `EditorUndoRedoManager` there. The core
  `UndoRedo` class works anywhere.

## Goals / Non-Goals

**Goals:**
- One undo step per stroke, resize and par choice, in the editor's history, without changing how painting looks or
  feels while the button is held.
- Unsaved tracking, Save, the editor's save and the quit question keep working as they do now.
- The undo logic can be tested headless.

**Non-Goals:**
- Undo of anything the course tool does not edit (inspector changes already have their own steps).
- Keeping the course tool's history in step with the file on disk (no "back to saved" detection).

## Decisions

### The panel records into an undo history it is given

The panel gets an `undo_redo: Object`, either the editor's `EditorUndoRedoManager` (set by `plugin.gd` from
`get_undo_redo()`) or a core `UndoRedo`, which the panel creates for itself when nothing is given. Tests use that
default and call its `undo()` and `redo()`. The two classes share `add_do_property`, `add_undo_property` and
`commit_action`, but differ in two calls:

- `create_action`: the editor's manager takes a context object and `mark_unsaved` (next decision), the core class does not.
- `add_do_method` and `add_undo_method`: the core class takes a `Callable`, the editor's manager takes an object, a
  method name and its arguments.

So the panel has one small function per difference, each with a branch for either class: one starts an action, one
adds the step's do and undo calls that mark its hole unsaved (next decisions). Everything else is the same code for both.

*Alternative:* a wrapper class with one implementation per history. More code for two call sites; rejected.

### Every action goes into the global history and does not mark it unsaved

With the editor's manager, an action starts with `create_action(name, UndoRedo.MERGE_DISABLE, panel, false, false)`,
then `force_fixed_history()`. The panel is a node outside any edited scene, so as context it puts the action in the
global history; fixing the history stops a hole with no path from asking for a scene's history and logging a mismatch.
The last `false` is `mark_unsaved`: the editor's history stays saved, the tool keeps tracking unsaved holes itself
(decided in exploration as B1 and C3).

*Alternatives:* the editor's default history choice (undo of a pathless hole would depend on the open scene), and
letting actions mark the history unsaved (a false `(*)` after the tool's own Save, and the editor's generic quit
question replacing the tool's message, which names holes the tool cannot save).

### Each step marks its hole unsaved, in both directions

Every action has a do and an undo method that mark *its* hole unsaved (bound to the hole, not the one shown at the time
of the undo). Undoing back to the saved state leaves the mark (decided in exploration as A1): simple, and it can only
warn too often, never lose an edit. The flag the editor's undo sets on the resource means the editor's save may write
such a hole too; writing it twice is harmless.

### A stroke is painted live and recorded once, already applied

The view keeps painting on every event as now and remembers the rows at the press. When the stroke ends, it emits one
signal with the hole and the rows before and after, only if they differ. The panel turns that into an action with
`rows` as do and undo property and commits it with `commit_action(false)`, as the change is already in place.

Marking unsaved stays separate from recording the step. The view keeps emitting `edited` on every event that changes
the rows, and the panel keeps marking the hole unsaved on it, as now. So a stroke still in progress already counts as an
unsaved edit: closing the editor before the button is released still asks, and the editor's save still writes it. The
recorded step only adds the undo and redo calls that mark the hole again later. Its do call does not run on a commit
without execute, and does not need to.

A stroke ends when the button is released, when a motion arrives without the button (released outside the view), when
the view is given another hole, when the view leaves the tree, and before the panel records a resize or par chosen
while the button is held (from the keyboard), so the stroke keeps its own step before that edit. The view's change of
hole and leaving the tree record the stroke for the hole that was painted, so a stroke is never lost from the history.

*Alternative:* one action per painted cell, merged with `MERGE_ENDS`. Merging joins consecutive actions of the same
name, so two strokes in a row would become one step; rejected.

### Resize and par are ordinary actions

Each resize button and each par choice that changes the hole becomes an action with `rows` or `par` as do and undo
property, committed and applied by the history (`commit_action()`), instead of assigning the property directly. Edits
that change nothing (a resize at a limit, the hole's own par) add no action, as they mark nothing today. Action names
say what was done, as the editor shows them in its log: "Paint tiles", "Add row at top", "Remove column at right",
"Set par to 5".

## Risks / Trade-offs

- [The plugin is disabled or reloaded while its steps are in the history] → The steps' mark methods point to a freed
  panel; the history skips calls to freed objects, and the property steps still undo the hole. The unsaved mark is lost
  with the panel anyway. Acceptable for a developer tool.
- [Undoing past the editor's own save, then editing again] → The editor marks a history unsaved for good when a new
  action is committed after an undo past its saved point, whatever `mark_unsaved` says (`commit_action`): that save can
  no longer be reached. After paint, editor save, undo, paint again and the tool's Save, the editor then shows `(*)` and
  asks its own "Save modified resources before closing?" although every hole is saved. Scripts cannot mark the
  history saved, and clearing it (`clear_history`) would also throw away undo steps and unsaved marks of other
  edits, so we accept it. The question is a false alarm, not a lost edit: saving writes the holes again, and the next
  save by the editor clears it. The spec states it in its own scenario, and the manual check runs the sequence.
- [The editor writes a hole that the tool would also write] → Two writes of the same content; harmless.
- [A hole with no path edited in both the Course tab and the inspector] → The inspector records its edits in the
  history of the scene open at the time, the tool in the global one. Each step restores the whole `rows` or `par`. While
  that scene is open, the editor undoes the newest step of either history first, so the order holds. After switching to
  another scene, undoing a Course tab step can overwrite a newer inspector edit of the same hole. Holes that are files of
  their own, or part of a file that is not a scene, go into the global history for both, so they keep one order. We
  accept it: the case needs an unsaved hole edited in two places and a change of scene, and putting the tool's steps
  in the scene's history would make undo depend on the open scene (see the decision above).
- [Undo of a hole that is no longer shown] → The step changes that hole and its own `changed` signal; the view only
  follows the shown hole, so nothing on screen changes. Covered by a scenario.
- [The editor-only parts (history choice, mismatch error, title and quit question) cannot run in the headless tests]
  → They are manual-check scenarios; the logic of steps and marks is tested with a core `UndoRedo`.
