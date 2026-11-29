---
inclusion: always
---
# Echo Archive architecture steering

Echo Archive is an audio-first deduction game built with Godot 4.5. Every conclusion a player must draw has to be available through sound; visuals are a secondary translation, never the only source of a clue.

## Invariants

- `AudioBusSetup` autoloads before the main scene and creates buses in this exact order: `Master`, `Ambience`, `World3D`, `Evidence`, `Reference`, `UI`, `Body`, `Calibration`.
- The `UI` bus keeps a high-pass filter at or above 3 kHz so interface sounds cannot mask evidence.
- Runtime audio is synthesized by `scripts/audio_gen.gd`; do not add downloaded music, sound effects, or voice assets.
- `main.gd` owns level transitions. Exactly one level owns input at a time: level 1 enables `Player`, `Room`, `SectorPad`, and `HintLadder`; level 2 enables `Level2`; level 3 enables `Level3`.
- Head turning is a mechanic, not a camera convenience. Godot 4's `AudioStreamPlayer3D` does not provide HRTF, so orientation must remain meaningful.
- Accessibility settings persist under `user://echo-archive-settings.cfg` and apply immediately to `Master`, `Evidence`, `UI`, and spectrum motion.
- Web and Windows exports must both remain playable with keyboard-only input.

## Change discipline

- Preserve the eight-bus order and the 47-second corridor duration unless a spec explicitly changes them.
- Add or update headless checks in `test/run_tests.gd` for any state-machine, audio-routing, input, or accessibility change.
- Keep the project portable: use `GODOT_BIN` or `godot` from PATH in scripts and documentation instead of machine-specific absolute paths.
- Bundle the SIL OFL Noto Sans SC font for Chinese UI; never depend on a system CJK font in the Web export.
