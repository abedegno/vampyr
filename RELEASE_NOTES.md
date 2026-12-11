# 0.3.0: browser and native preview

The shared Free Pascal gameplay now builds to WebAssembly and runs in a browser
worker, using original assets and a small indexed BGI browser adapter.

- Pinned FPC compiler source, npm lockfile and a reproducible local bootstrap.
- Original bitmap font, EGA palette/page/image semantics and speaker audio.
- Existing blocking input/delay flow suspended without cross-origin isolation.
- Original 77-byte saves, browser persistence, file export and file import.
- Real Chromium tests for creation, movement, save/refresh/resume, import/export,
  invalid-save rejection and user-gesture audio/mute controls.
- A tested static preview published by the browser workflow.
- Windows x64, Linux x64/ARM64 and macOS Apple Silicon/Intel downloads.
- Tagged releases built, tested and packaged automatically, with checksums and
  self-contained source, original DOS and offline web bundles.
- Correct EGALo 200-line colours in browser/native adapters, checked against all
  64 palette inputs read back from the original Turbo Pascal driver.
- Safari playback audio-session selection and Sound-toggle recovery after audio
  suspension, with real PCM checks in Chromium and touch-profile WebKit.
- On-screen movement, prompt/command keys and phone text entry, with portrait and
  landscape touch-only gameplay tests and safe skill-key repeat cancellation.

The byte-matching Turbo Pascal reference and published native `v0.2.0` preview
remain unchanged. Other browsers and a complete browser story
playthrough remain additional validation work.

# 0.2.0: native Free Pascal preview

The complete recovered gameplay now compiles natively using Free Pascal TP mode
and the existing SDL_bgi 3.0.4 graphics/font implementation, with an SDL2 adapter
for EGA palette semantics, keyboard input and speaker audio.

- Original assets, original 77-byte saves, and packed monster/entity records.
- Separate writable saves, case-insensitive asset lookup, and `--mute`.
- Native pointer/image sizes and DOS-aligned image capacity.
- Headless tests for the real character-creation, exploration, castle, save/load,
  and ranged-combat paths, plus graphics/input/audio contracts.
- All five quest rewards and duplicate claims, afterlife loading, resurrection,
  and the complete ending animation and saved state, using fixture scenarios.
- Pinned SDL2 2.32.10 runtime builds and packages with original assets.
- Windows, Linux and macOS CI, including package relocation checks.

The byte-matching reference and preservation release `v0.1.0` remain unchanged.
This native release is a preview: a complete story playthrough remains additional
validation work. Native random streams are not claimed to match the DOS executable.
