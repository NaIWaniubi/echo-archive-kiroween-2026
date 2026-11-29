# Echo Archive delivery record

## Product

Echo Archive / 回声档案 — an offline, audio-first deduction game built with Godot 4.5. The player solves three evidence rooms using spatial audio, synthesized environmental sound and accessible keyboard controls.

## Live URLs

- **Play in browser:** <https://alight-echo-archive-2026.web.app/>
- **Public repository:** <https://github.com/NaIWaniubi/echo-archive-kiroween-2026>
- **Windows release:** <https://github.com/NaIWaniubi/echo-archive-kiroween-2026/releases/latest>

## Verified artifacts

| Artifact | Evidence |
|---|---|
| Browser build | Firebase Hosting root, HTML, JS, PCK, Wasm and both audio worklets return HTTP 200 |
| Browser smoke | Chinese UI renders; `V` toggles spectrum; `C` opens the accessibility menu and pauses the game |
| Windows build | `echo-archive.exe` (96,762,368 bytes) + `echo-archive.pck` (13,341,416 bytes) |
| Automated suite | **76 checks, 0 failures** through `.kiro/hooks/run-tests.ps1`; clean shutdown with no ObjectDB leak warning |
| Demo video | Public YouTube <https://youtu.be/H67yXszTfFs>; H.264/AAC MP4, 960×540, 30 fps, 15 seconds; oEmbed HTTP 200 |
| Preview | Animated GIF, 640×360, 525,330 bytes |
| Screenshots | Windows level 1/2/ending plus public Web start and accessibility menu |
| External audio/images | None; all game audio is synthesized at runtime |
| Font | Noto Sans SC bundled under SIL OFL 1.1 |
| Kiro config | Root `.kiro/` with steering, spec and Stop hook committed |
| Kiro final review | Kiro IDE 1.5.49, same Builder ID: **PASS** on all browser-release acceptance criteria |

## Portable test command

```powershell
$env:GODOT_BIN = "C:\path\to\Godot_v4.5-stable_win64_console.exe"
powershell -NoProfile -ExecutionPolicy Bypass -File .kiro/hooks/run-tests.ps1
```

Result: `Echo Archive tests: 76 checks, 0 failures`.

Direct equivalent:

```powershell
& $env:GODOT_BIN --headless --path . --script res://test/run_tests.gd
```

## Export commands

```powershell
& $env:GODOT_BIN --headless --path . --export-release Web build/web/index.html
& $env:GODOT_BIN --headless --path . --export-release "Windows Desktop" build/windows/echo-archive.exe
```

## Browser verification evidence

- Public root loaded the real Godot canvas, not a fallback or error page.
- Chinese text rendered as `雨夜档案室。用 Q 和 E 转头，找到她。` and `扇区 1 / 8`.
- `V` revealed the spectrum panel.
- `C` displayed `无障碍与声音设置` with master, evidence, UI, reduced-motion and restart/resume controls.
- All runtime assets were requested individually from the public Hosting URL and returned HTTP 200.

## Submission narrative

- **Accessibility:** the core loop does not depend on seeing the screen; `V` enables an optional spectrum view.
- **Audio design:** eight buses isolate UI, evidence, reference, world and body sounds.
- **Technical depth:** rain, breath, cloth, footsteps, heartbeat and earcons are generated as PCM at runtime.
- **Narrative:** a missing archivist, three tapes and a final testimony choice.
- **Reproducibility:** portable source, 76 headless checks, Web and Windows exports, and a Kiro Stop hook are included.
- **Kiro:** steering constraints, a browser-release spec, and an automated verification hook are committed in `.kiro/`.

## Release status

- Public repository, Firebase Hosting, GitHub Release and YouTube demo are published.
- Kiro IDE final engineering review: **PASS**.
- Devpost final submission: **Project submitted!** — <https://devpost.com/software/echo-archive>
