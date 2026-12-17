# Instructions for Copilot reviews

A small turn-based golf game for mobile (portrait), built with Godot 4.7 and GDScript. The full project rules, and the
complete review rules, are in `AGENTS.md` at the repository root ("Code Review Rules"). This file repeats the ones
reviews most need; keep it in step with `AGENTS.md`.

## Work in progress

- Broken game data during design is part of the workflow, not a defect. The course tool may create and save holes and
  courses that break the hole-format rules. A new hole starts blank on purpose (no tee, no cup, par 0), so the designer
  starts from an empty grid and nothing suggests where things should go.
- The guard is the course tests: CI blocks a merge to `main` while any hole on a course breaks a rule, so broken data
  never ships. Don't flag plans or code that allow broken intermediate states, and don't suggest starter templates,
  pre-filled content or blocked saves to avoid them.
- Flag only what would let broken data reach `main` or a build: weakened course checks, data the tests don't cover, or
  an export that bypasses them.

## Specs and planning

- `openspec/specs/` is the source of truth for the game's rules. A PR that changes a rule needs an OpenSpec change
  (`openspec/changes/<name>/`) with spec deltas. Flag rule changes without one, and code that contradicts a scenario.
- A PR may carry only an OpenSpec proposal (proposal, spec deltas, design, tasks) and no code yet. Review it as a plan:
  flag contradictions between specs, scenarios that cannot be tested, and gaps that would make the implementation
  wrong. Decisions the proposal states as made by the maintainer are not defects; question them only when they break
  a spec or `docs/vision.md`.
- Specs state behaviour, not implementation: flag class or function names and exact balance values in specs.
- `docs/vision.md` is edited only by the maintainer. Flag any other edit to it, and changes that contradict it.

## Workflow and hygiene

- Commit messages and PR titles follow Conventional Commits, with a type that matches the change.
- An OpenSpec change's `proposal.md` starts with `Issue: #N`, and its PR description says `Closes #N`.
- A new or renamed `.gd` file needs its `.gd.uid` file in the same PR. Static typing everywhere in new GDScript.
- Tests must not hide logged errors, and CI must not be weakened (skipped tests, `continue-on-error`, path filters,
  a renamed `tests` job).
