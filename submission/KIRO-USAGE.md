# Kiro workflow and verification plan — Echo Archive

> Status: **Final Kiro IDE engineering review: PASS.** Kiro CLI 3.7.1 and Kiro IDE 1.5.49 were signed in with the project owner's Builder ID (`cs6210501@gmail.com`). The CLI review requests returned AWS `TemporarilySuspendedError`; support request `56997655-958f-48b7-9a0d-ee1d8df3e2ee` was submitted. The final review then completed in Kiro IDE with all browser-release acceptance criteria passing.

## Final engineering review

Kiro IDE reviewed the real repository without modifying files and returned **PASS** for:

- architecture steering and fixed audio-bus order;
- the headless suite: **76 checks, 0 failures**, with clean shutdown and no ObjectDB leak;
- bundled Noto Sans SC and its OFL license;
- committed `.kiro/` steering, spec and verification hook;
- Firebase Hosting configuration and all six public Web runtime assets returning HTTP 200;
- keyboard accessibility and pause/resume behavior;
- Windows EXE/PCK release assets;
- the published GitHub Release `v1.0.0`.

Authoritative release evidence: `index.html`, `index.js`, `index.pck`, `index.wasm`, `index.audio.worklet.js` and `index.audio.position.worklet.js` all returned HTTP 200. GitHub Release `v1.0.0` is published with `echo-archive-source.zip` and `echo-archive-windows.zip`.

## Toolchain

- **Kiro CLI:** 3.7.1 (official Windows MSI, SHA-256 verified by the installer).
- **Engine:** Godot 4.5 stable.
- **Workspace:** Echo Archive / 回声档案.

Kiro was treated as an engineering agent inside the real Godot repository, not as a copywriter. The project keeps its Kiro configuration at the repository root so judges can inspect and reproduce the workflow.

## Steering

`.kiro/steering/architecture.md` encodes the invariants that are easiest to break accidentally:

- fixed eight-bus order;
- UI high-pass at or above 3 kHz;
- exactly one level owns input at a time;
- head turning is a mechanic because Godot 4 lacks HRTF;
- runtime audio remains procedural and deterministic;
- Web and Windows must share the same accessible keyboard loop;
- Chinese UI must use the bundled Noto Sans SC font.

`.kiro/steering/quality.md` defines the release gate: headless tests, Web asset checks, browser smoke steps, Windows smoke test, and repository hygiene.

## Spec-driven work

`.kiro/specs/001-browser-release/` contains the requirements, design and task list for turning the Windows-only build into a public browser release without losing accessibility parity.

The spec forced explicit acceptance criteria:

1. Web runtime assets load successfully.
2. Chinese glyphs render without system CJK fonts.
3. `V` toggles the spectrum.
4. `C` opens the accessibility menu and pauses the game.
5. The existing 76-check suite remains green.
6. The Windows release remains available.

## Agent hook

`.kiro/hooks/verify-godot.json` is a Kiro V3 `Stop` hook. It runs:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .kiro/hooks/run-tests.ps1
```

The script resolves Godot from `GODOT_BIN` or `PATH`, runs `res://test/run_tests.gd`, and returns Godot's exit code. This makes verification part of the agent loop instead of a manual afterthought.

## Engineering review focus

The Kiro review was scoped to release-critical questions:

- Does the Web export preserve the audio-first input loop?
- Is the CJK font bundled and licensed correctly?
- Are the accessibility controls reachable and pausing/resuming correctly?
- Do the public runtime assets return HTTP 200?
- Does the headless suite shut down cleanly without leaked audio resources?
- Is the public repository free of credentials, caches and machine-specific state?

## Reproduce

```powershell
$env:GODOT_BIN = "C:\path\to\Godot_v4.5-stable_win64_console.exe"
kiro-cli chat --v3 --no-interactive --trust-workspace --trust-all-tools `
  "Review Echo Archive against .kiro/steering and .kiro/specs/001-browser-release. Run the verification hook, inspect the Web and Windows release paths, and report only concrete issues with file and line references."
```

The committed hook then runs the same headless suite used for final acceptance.
