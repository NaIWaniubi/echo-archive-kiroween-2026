# Spec 001 — Browser release and accessibility parity

**Status:** Implemented  
**Date:** 2026-11-30

## User story

As a judge or player using a modern browser, I want to open Echo Archive from a public URL and play the same audio-first deduction loop with readable Chinese UI and accessible sound/motion controls, without installing Windows binaries.

## Acceptance criteria

1. A Godot Web export exists at `build/web/index.html` and loads `index.js`, `index.pck`, `index.wasm`, and both audio worklets with HTTP 200.
2. Chinese UI uses the bundled Noto Sans SC font under the SIL Open Font License.
3. The public Firebase Hosting URL loads the game and all runtime assets.
4. Keyboard input reaches the canvas: `V` toggles the spectrum and `C` opens the accessibility menu.
5. The accessibility menu pauses the game, exposes master/evidence/UI levels and reduced motion, and resumes cleanly.
6. The existing headless suite still passes with no regressions.
7. The Windows desktop export remains available as a release artifact.

## Non-goals

- HRTF spatial audio.
- Cloud saves or accounts.
- Touch-only controls.

## Risks and mitigations

- **Browser font fallback:** bundle Noto Sans SC and set it as the project theme font.
- **Audio autoplay policy:** require a user gesture through normal canvas focus/input; keep all clues replayable.
- **Web TTS differences:** retain earcon fallback when `DisplayServer.tts_get_voices()` is empty.
- **Large Wasm payload:** verify public asset responses and use long-lived caching for immutable runtime files.
