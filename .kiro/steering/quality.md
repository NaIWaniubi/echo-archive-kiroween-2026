---
inclusion: always
---
# Echo Archive quality steering

## Required verification

Run the headless suite before declaring a change complete:

```powershell
$env:GODOT_BIN = "C:\path\to\Godot_v4.5-stable_win64_console.exe"
powershell -NoProfile -File .kiro/hooks/run-tests.ps1
```

The suite must report `76 checks, 0 failures` or a deliberately updated count with new coverage. Do not weaken assertions to make a failure disappear.

## Release checks

- Windows: export `Windows Desktop`; smoke-test `build/windows/echo-archive.exe` with its adjacent PCK.
- Web: export `Web`; verify `index.html`, `index.js`, `index.pck`, `index.wasm`, and both audio worklets load.
- Browser smoke: Chinese text renders, `V` toggles the spectrum, `C` opens the accessibility menu, and the menu pauses/resumes the game.
- Keep `build/` and `.godot/` out of Git. Publish binaries through GitHub Releases and the Web build through Firebase Hosting.
- Never commit credentials, tokens, cookies, `user://` data, or machine-specific browser profiles.

## Documentation

- `README.md` is the judge-facing entry point and must contain portable run/test/export commands plus live URLs.
- `submission/DELIVERY.md` records measured evidence, not aspirations.
- `submission/AI-USAGE-AND-ASSET-DECLARATION.md` must disclose Kiro and the bundled Noto Sans SC font license.
