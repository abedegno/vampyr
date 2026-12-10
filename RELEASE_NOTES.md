# Unreleased 0.2.0: native Free Pascal port

The complete recovered gameplay now compiles natively using Free Pascal TP mode
and the existing SDL_bgi 3.0.4 graphics/font implementation, with an SDL2 adapter
for EGA palette semantics, keyboard input and speaker audio.

- Original assets, original 77-byte saves, and packed monster/entity records.
- Separate writable saves, case-insensitive asset lookup, and `--mute`.
- Native pointer/image sizes and DOS-aligned image capacity.
- Headless tests for the real character-creation, exploration, castle, save/load,
  and ranged-combat paths, plus graphics/input/audio contracts.
- macOS/Apple Silicon validation and Linux CI; Windows packaging not yet verified.

The byte-matching reference and preservation release `v0.1.0` remain unchanged.
No new stable release tag is created by these development changes. A full story
playthrough remains additional validation work.
