# Design — Browser release and accessibility parity

## Export path

Add a `Web` preset beside the existing `Windows Desktop` preset. Export with Godot 4.5 stable to `build/web/index.html`. Keep thread support disabled for maximum browser compatibility.

## Font path

Bundle `assets/fonts/NotoSansSC-VF.ttf` with its upstream `OFL.txt`. Set `gui/theme/custom_font` in `project.godot` so every `Label`, `Button`, and default theme control inherits the CJK-capable face.

## Hosting path

Deploy `build/web` as a Firebase Hosting public directory. Set explicit `application/wasm` and JavaScript content types and cache immutable runtime assets for one hour. Keep source, tests, docs, and `.kiro` in the public GitHub repository while generated build output stays ignored.

## Verification path

1. Run `.kiro/hooks/run-tests.ps1` through the Kiro `Stop` hook.
2. Load the local Web export in a real browser.
3. Confirm Chinese glyph rendering.
4. Send `V` and `C` keyboard events to the focused canvas and inspect the rendered state.
5. Deploy and request every runtime asset from the public Hosting URL.

## Rollback

The Windows preset and existing PCK/EXE pipeline are unchanged. A failed Web export or browser smoke does not alter the desktop release path.
