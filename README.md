# Echo Archive / 回声档案

> **盲人是第一公民的纯音频推理游戏。** Godot 4.5，全程离线，无外部音频或图片素材。

[![Play in browser](https://img.shields.io/badge/Play-Web-2563eb)](https://alight-echo-archive-2026.web.app/)
[![Download Windows](https://img.shields.io/badge/Download-Windows-111827)](https://github.com/NaIWaniubi/echo-archive-kiroween-2026/releases/latest)
[![License: AGPL-3.0-or-later](https://img.shields.io/badge/Code-AGPL--3.0--or--later-blue)](LICENSE)
[![Kiroween 2026](https://img.shields.io/badge/Kiroween-2026-7c3aed)](https://kiroween.devpost.com/)

## Play

**Browser:** <https://alight-echo-archive-2026.web.app/>

**Windows:** download the latest release from [GitHub Releases](https://github.com/NaIWaniubi/echo-archive-kiroween-2026/releases/latest), extract it, and run `echo-archive.exe`. Keep `echo-archive.pck` in the same folder.

Headphones are strongly recommended. Click the game canvas once to focus it before using the keyboard. Browser audio starts after your first interaction, matching normal Web Audio autoplay rules.

## Story

You are Lin Yan, the blind archivist of the Echo Archive Bureau. The director is dead, three tapes remain, and every conclusion must be built from sound.

1. **雨夜档案室** — turn to locate Zhou Ying among eight sectors.
2. **四十七秒** — identify floor materials and reconstruct a corridor route.
3. **底噪** — use band-pass sweeping and an A/B reference to recover a missing 0.4-second cane tap, then decide whether it came from this room.

## Controls

| Key | Action |
|---|---|
| `Q` / `E` | Turn left / right by 45° |
| Hold `Space` | Hold breath for 6 seconds; silences the Body bus |
| `←` / `→` | Move the eight-sector cursor / scrub tape |
| `Enter` | Submit |
| `1–4` | Choose material / answer |
| `Backspace` | Undo |
| `R` | Replay |
| Hold `Tab` + `↑/↓` | Level 3 band-pass sweep |
| Hold `3` | Level 3 clean A/B reference |
| `Shift` + `←/→` | Faster tape scrubbing |
| `H` | Speak current status |
| `V` | Toggle spectrum visualisation |
| `C` | Open accessibility and sound settings |

## Audio-first architecture

Eight buses are created in a fixed order:

`Master / Ambience / World3D / Evidence / Reference / UI / Body / Calibration`

The UI bus is high-passed at 3 kHz so interface sounds never mask evidence. All game audio is synthesized at runtime by `scripts/audio_gen.gd` as 16-bit mono, 22.05 kHz PCM. There are no downloaded music, sound-effect, or voice files.

Godot 4's `AudioStreamPlayer3D` provides panning and distance attenuation but not HRTF. Head turning is therefore the core verb: it resolves the same front/back ambiguity a blind listener resolves in a real room.

The Web build bundles Noto Sans SC under the SIL Open Font License so Chinese UI does not depend on fonts installed on the player's machine.

## Run from source

Install **Godot 4.5 stable** and set `GODOT_BIN` to the console executable.

```powershell
$env:GODOT_BIN = "C:\path\to\Godot_v4.5-stable_win64_console.exe"
& $env:GODOT_BIN --path .
```

## Test

```powershell
$env:GODOT_BIN = "C:\path\to\Godot_v4.5-stable_win64_console.exe"
powershell -NoProfile -ExecutionPolicy Bypass -File .kiro/hooks/run-tests.ps1
```

The headless suite currently reports **76 checks, 0 failures**. It covers bus routing, frequency separation, synthesized audio, 47-second corridor duration, hidden tape data, input, all three level state machines, endings, replay buffering, and accessibility settings.

## Export

```powershell
$env:GODOT_BIN = "C:\path\to\Godot_v4.5-stable_win64_console.exe"
& $env:GODOT_BIN --headless --path . --export-release Web build/web/index.html
& $env:GODOT_BIN --headless --path . --export-release "Windows Desktop" build/windows/echo-archive.exe
```

Deploy the Web build with:

```bash
npx firebase-tools --config firebase.json deploy --only hosting --project alight-echo-archive-2026
```

## Kiro workflow

This repository intentionally commits its root `.kiro/` directory.

- **Steering:** audio-first invariants, bus order, input ownership, portability, and release checks.
- **Spec:** `.kiro/specs/001-browser-release/` records the browser-release requirements, design, and tasks.
- **Hook:** `.kiro/hooks/verify-godot.json` runs the headless Godot suite when a Kiro agent stops.
- **Kiro:** CLI 3.7.1 and Kiro IDE 1.5.49 were used with the project owner's Builder ID. After the CLI review was temporarily suspended and a support request was submitted, Kiro IDE completed the final engineering review: **PASS** on all browser-release acceptance criteria, including the 76/0 headless suite, Chinese font bundling, `.kiro` workflow, Firebase configuration, accessibility, Windows assets and deployed Web artifacts.

See [`submission/KIRO-USAGE.md`](submission/KIRO-USAGE.md) for the development write-up.

## Project layout

```text
echo-archive/
├── .kiro/                 # steering, spec, and verification hook
├── assets/fonts/          # Noto Sans SC + OFL license
├── scenes/                # main and demo scenes
├── scripts/               # audio, input, levels, accessibility, visualisation
├── test/run_tests.gd      # headless verification suite
├── submission/            # devlogs, delivery evidence, demo media
├── project.godot
├── export_presets.cfg     # Windows Desktop + Web
└── firebase.json
```

## Demo and evidence

- Browser demo: <https://alight-echo-archive-2026.web.app/>
- 15-second demo video: see the Devpost submission.
- 15-second public demo: <https://youtu.be/H67yXszTfFs>
- Loop preview: [`submission/echo-archive-preview.gif`](submission/echo-archive-preview.gif)
- Screenshots: [`submission/screenshots/`](submission/screenshots/)
- Delivery evidence: [`submission/DELIVERY.md`](submission/DELIVERY.md)
- Developer logs: [`devlog-01`](submission/devlog-01.md), [`devlog-02`](submission/devlog-02.md), [`devlog-03`](submission/devlog-03.md)
- AI and asset declaration: [`submission/AI-USAGE-AND-ASSET-DECLARATION.md`](submission/AI-USAGE-AND-ASSET-DECLARATION.md)

## Known limits

- System TTS availability varies by platform. When no voice is available, the game falls back to distinct earcons without blocking progression.
- Spatial audio is pan/distance based rather than HRTF; head turning is an intentional mechanic that makes the limitation part of the design.

## License

Code is licensed under **AGPL-3.0-or-later**; see [`LICENSE`](LICENSE). Original non-code content is licensed under **CC BY 4.0**; see [`CONTENT-LICENSE.txt`](CONTENT-LICENSE.txt). Godot is MIT-licensed. Noto Sans SC is licensed under the SIL Open Font License; see [`assets/fonts/OFL.txt`](assets/fonts/OFL.txt).
