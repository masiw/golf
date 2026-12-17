# Security Policy

## Supported versions

Versions before 1.0 are pre-releases for testing. Only the latest `main` branch is supported, and fixes land there.
Once the game is released, this section will list the supported releases.

## Reporting a vulnerability

Please don't report security problems in public issues, pull requests or discussions.

Report them privately through GitHub instead: open the repository's **Security** tab and choose
**Report a vulnerability**, or go straight to
[the private report form](https://github.com/masiw/golf/security/advisories/new).
Only the maintainer can see the report.

Please include:

- what the problem is and what someone could do with it
- the steps to reproduce it, or a hole file or other input that shows it
- the commit or version you tested

This is a small project maintained in spare time. Reports are handled on a best-effort basis:
you'll get a first reply within 14 days. No date for a fix is promised, but you'll hear how it is going,
and you'll be credited in the advisory if you want to be.

## Scope

In scope:

- the game's own code (`scripts/`, `main.tscn`, `ui/`)
- how the game reads hole and course files (`holes/`, `courses/`)
- the tooling and CI in this repository (`tools/`, `.github/workflows/`)

Out of scope:

- bugs in the Godot engine itself. Report those to the Godot project, see
  [its security policy](https://github.com/godotengine/.github/blob/master/SECURITY.md).
- problems in a modified copy or fork of the game

The game has no accounts, servers or online play yet. When those are planned, this policy and the review
rules in `AGENTS.md` will be updated with them.
