# Kiroween 2026 submission copy

## Project name

Echo Archive / 回声档案

## Tagline

A blind-first audio deduction game where every clue is synthesized in real time and no conclusion depends on seeing the screen.

## Category

**Frankenstein** — combines audio-only deduction, procedural PCM synthesis, spatial listening, accessible visual translation, Godot 4.5, and a browser/desktop dual release in one compact game.

## Short description

Echo Archive is a three-chapter audio mystery about a blind archivist solving a director's death from three damaged tapes. Players turn to locate a voice, identify floor materials to rebuild a corridor route, and recover a hidden cane tap with band-pass sweeping and A/B comparison. All sound is generated in code, the core loop is fully keyboard accessible, and the same project runs in the browser and on Windows.

## Long description

### What it does

Echo Archive makes hearing the primary investigation tool rather than an accessibility option. The player takes the role of Lin Yan, a blind archivist, and solves three evidence rooms:

1. **Rainy Archive** — use 45° head turns to locate a voice among eight sectors.
2. **Forty-Seven Seconds** — distinguish wood, carpet, tile and grating footsteps, then reconstruct the recorded route.
3. **Noise Floor** — scrub a damaged tape, sweep a band-pass filter, compare a clean A/B reference, and decide whether a recovered cane tap belongs to the room.

The game includes a persistent accessibility menu with separate master, evidence and UI levels, reduced-motion control, pause/resume and restart. A spectrum view is optional and read-only. When system TTS is unavailable, distinct earcons preserve every critical state change.

### How it was built

- Godot 4.5 stable, GDScript, GL Compatibility renderer.
- Eight fixed audio buses; UI high-passed at 3 kHz to avoid masking clues.
- Runtime 16-bit mono 22.05 kHz PCM synthesis for rain, breath, cloth, creaks, heartbeat, four footstep materials, corridor audio, tape noise, cane taps and earcons.
- Deterministic noise seeds make the audio reproducible.
- Three independent level state machines with exactly one input owner at a time.
- Head turning is a mechanic because Godot 4's `AudioStreamPlayer3D` does not provide HRTF.
- Web and Windows exports share the same source and test suite.
- Noto Sans SC is bundled under SIL OFL so Chinese UI renders on machines without CJK fonts.

### Verification

- `76 checks, 0 failures` in the headless Godot suite.
- Public Web build: <https://alight-echo-archive-2026.web.app/>
- Browser smoke verified Chinese rendering, `V` spectrum toggle and `C` accessibility menu.
- All public runtime assets return HTTP 200.
- Windows EXE + PCK smoke test exits successfully.

## Links

- **Working app:** https://alight-echo-archive-2026.web.app/
- **Public GitHub:** https://github.com/NaIWaniubi/echo-archive-kiroween-2026
- **Windows release:** https://github.com/NaIWaniubi/echo-archive-kiroween-2026/releases/latest
- **Demo video:** https://youtu.be/H67yXszTfFs (Public; oEmbed HTTP 200)
- **Kiro usage:** https://github.com/NaIWaniubi/echo-archive-kiroween-2026/blob/main/submission/KIRO-USAGE.md

## Built with

`godot` `gdscript` `audio` `accessibility` `procedural-generation` `kiro` `firebase` `github`

## Kiro usage summary

Kiro CLI 3.7.1 and Kiro IDE 1.5.49 were used with the project owner's Builder ID. After the CLI review was temporarily suspended and support request `56997655-958f-48b7-9a0d-ee1d8df3e2ee` was submitted, Kiro IDE completed the final engineering review and returned **PASS** on every browser-release acceptance criterion. The project commits root-level steering for audio/input/portability invariants, a browser-release spec with requirements/design/tasks, and a Kiro Stop hook that runs the 76-check headless suite. The review verified the Web/Windows compatibility path, CJK font bundling, accessibility behavior, repository hygiene, all six public Web runtime assets and the published Windows/source release assets.
