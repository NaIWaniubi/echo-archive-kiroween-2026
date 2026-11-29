# Kiro workflow

This directory is intentionally committed. It contains the project-specific steering, spec, and hook used to develop and verify Echo Archive.

- `steering/architecture.md` — audio-first invariants, bus order, input ownership, Web/Windows constraints.
- `steering/quality.md` — required tests, release smoke checks, and repository hygiene.
- `specs/001-browser-release/` — requirements, design, and task record for the browser release and accessibility parity.
- `hooks/verify-godot.json` — Kiro V3 `Stop` hook that runs the headless Godot suite through `run-tests.ps1`.

Set `GODOT_BIN` to a Godot 4.5 executable before running Kiro so the hook can verify changes automatically.
