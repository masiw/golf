# Golf

[![Tests](https://github.com/masiw/golf/actions/workflows/tests.yml/badge.svg)](https://github.com/masiw/golf/actions/workflows/tests.yml)

A small turn-based golf game for mobile, made with Godot 4.7. Tap a tile to aim, then time your swing:
lock the direction, then the power. 18 holes with trees, water, bunkers and rough.

## Development

- Open `project.godot` in Godot 4.7.
- Course tool: selecting a hole file in the editor shows it in the Course tab, next to 2D, 3D and Script. There you paint tiles, add or remove rows and columns, set par and save the hole file (the editor's own save saves edited holes too). As you edit, the tab lists what is wrong with the hole: the same hole-format checks the course tests run, in the same words. A broken hole can still be saved; the course tests keep it off `main`. Every edit, a whole paint stroke included, is one step that the editor's undo and redo (Ctrl+Z, Ctrl+Shift+Z) take back and make again. It is a developer tool and never ships with the game.
- Tests: set `GODOT` to the Godot console executable, then run `tools/run_tests.sh` (Git Bash on Windows). GitHub Actions runs them on every push, and a pull request can only merge once they pass.
- Game rules: specified with [OpenSpec](https://github.com/Fission-AI/OpenSpec) in [openspec/specs](openspec/specs). Install the CLI with `npm install -g @fission-ai/openspec`.
- Architecture, workflow, conventions and review rules: see [AGENTS.md](AGENTS.md).
- Every change goes through a branch and a pull request (Copilot and Codex review them). Commits follow [Conventional Commits](https://www.conventionalcommits.org/); see `AGENTS.md`.
- Next steps: see [todo.md](todo.md), the [issues](https://github.com/masiw/golf/issues) and the [project board](https://github.com/users/masiw/projects/6/views/1). Moving issues on the board from the command line (`tools/issue_status.sh`) needs the GitHub CLI with the `project` scope: `gh auth refresh -h github.com -s project`.
