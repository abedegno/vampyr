# Vampyr Pascal recovery

The recovered Pascal sources build the supplied DOS version of Vampyr, The Talisman of Invocation, byte for byte.

The reference and rebuilt executable each contain 180,592 bytes and have SHA-256 `efcb03d74aa640742afbcdfdae4ac036ddd0a28d5f583e8cb25f6f534a579e95`.

## Build and verify

Run `python3 tools/release.py check` from the monorepo root after supplying the
locked Turbo Pascal files. See [the build guide](../docs/build.md) for setup.
The wrapper generates the Borland graphics object locally and checks the
entire executable after Exhume's unit and mutation checks.

## Source organization

- `VAMPYR.PAS` contains the main program and commands.
- `SHOPS.PAS` contains interactions, training, travel, and the ending.
- `GAMEIO.PAS` contains game and asset loading.
- `MONSTERS.PAS` contains encounter generation and movement.
- `COMBAT.PAS` contains equipment, statistics, spells, and combat.
- `WORLD.PAS` contains world rendering and visibility.
- `TITLE.PAS` contains character creation, menus, and display initialization.
- `TEXTIO.PAS` contains text output, ratings, and keyboard helpers.
- `MUSIC.PAS` contains music and sound effects.
- `GLOBALS.PAS` declares the player, maps, monster records, inventory, graphics buffers, and other shared variables. Small variant records retain overlapping array views required by the original layout.
- `BGIDRVR.PAS` links `EGAVGA.OBJ`, generated from the supplied stock Borland EGAVGA driver. SYSTEM, CRT, and GRAPH come from the pinned Turbo Pascal installation.

The source uses conventional Turbo Pascal formatting, descriptive routines and variables, and natural records rather than raw memory views. Routine names, unit names, field names, and record interpretations are inferred. Original comments and identifier spellings cannot be established from the executable. Named constants identify regions, races, effects, cursor keys, boat directions, combat results, and file sizes. Coordinates consistently use X and Y. [Data formats](../docs/data-formats.md) documents disk records, overlapping fields, and special encodings. [State semantics](../docs/state-semantics.md) explains the named quest flags, reward claims, backpack slots, and monster abilities. Naming evidence is recorded in `original/re/source-names.json`; sound names are also supported by the modern refactor’s matching WAV assets. This is reconstructed Pascal source. The complete executable comparison establishes its byte identity with the supplied reference.

`original/re/rebuild-proof.json` records the final executable, source, compiler, and toolkit hashes. `exhume.toml` and `original/re/*.toml` configure Exhume. Intermediate analysis and independent verification evidence remain under `build/`.
