@AGENTS.md

## Claude Code specifics

- `$GODOT` is set per machine in `.claude/settings.local.json` (gitignored), under `env`.
- `.claude/settings.json` allows the test script and the read-only godot-ai tools without prompts.
- When the Godot editor is open with the godot-ai plugin, the `mcp__godot-ai__*` tools can run the game,
  take screenshots and read logs. Use them to check visual changes. Its `test_run` tool is a different
  runner from ours. Use `tools/run_tests.sh`.
- OpenSpec skills (`/openspec-explore`, `/openspec-propose`, `/openspec-apply-change`, `/openspec-archive-change`)
  live in `.claude/skills/`. They need the `openspec` CLI (`npm install -g @fission-ai/openspec`).
- Put the shared instructions in `AGENTS.md`, not here, so Codex sees them too.
