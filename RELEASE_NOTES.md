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
