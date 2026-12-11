# Changelog

## 0.3.0 — browser and native preview

- Play the shared Pascal game in a browser using WebAssembly, including iPhone
  and iPad touch controls, original speaker music and persistent saves.
- Import/export original 77-byte DOS saves.
- Correct native/browser EGA colors against all 64 inputs captured from the
  original Turbo Pascal graphics driver.
- Restore Safari audio after suspension and select its playback audio session.
- Add Linux ARM64 and Intel Mac builds alongside Windows x64, Linux x64 and
  Apple Silicon macOS.
- Automate tested tagged releases, checksums, source/DOS/offline web bundles,
  and GitHub Pages deployment after Chromium and WebKit tests.
- Add screenshots, platform downloads and contributor guidance.

Native and browser ports remain previews; a complete story playthrough is pending.
The original Pascal source and historical assets are unchanged.

## 0.2.0 — native Free Pascal preview

- Compile the recovered gameplay natively with Free Pascal and SDL2/SDL_bgi.
- Package Windows, Linux and macOS builds with the original assets and runtime.
- Verify packed records, DOS saves, graphics/input/audio contracts, character
  creation, world/castle loading, ranged combat, quests, death and ending scenarios.

## 0.1.0 — preservation baseline

- Recover readable Turbo Pascal application source and provenance evidence.
- Rebuild the complete supplied DOS executable byte for byte, including its
  header and 4,026 relocation entries.
- Preserve all original distribution files and pinned compiler/dependency hashes.
- Produce deterministic self-contained source and DOS distributions.
