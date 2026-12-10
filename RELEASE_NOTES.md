# Vampyr preservation baseline 0.1.0

The recovered Turbo Pascal 5.5 application source rebuilds the supplied DOS
version 2.0 executable byte for byte. This is reconstructed readable Pascal;
identifier names and comments are inferred, not original debug symbols.

Included in this monorepo and release:

- All 49 original game distribution files, preserved unchanged and checksummed.
- Eleven recovered Pascal source files with named game state, quest flags,
  inventory fields, monster abilities, and documented file formats.
- Pinned Exhume dependency and compiler/library/driver hashes.
- Build verification, mutation detection, deterministic packaging tests, and CI.
- A reserved directory for the future Free Pascal port; no port is included yet.

Validation: nine application units, 92/92 registered routines and private code,
136,153/136,153 matched bytes, deliberate mutation rejected, and complete
180,592-byte executable identity including the header and relocations.

Executable SHA-256:
`efcb03d74aa640742afbcdfdae4ac036ddd0a28d5f583e8cb25f6f534a579e95`.

Download the `-dos.zip` to play in a DOS emulator, or the self-contained
`-source.tar.gz` to reproduce the build. The source archive includes the pinned
Exhume dependency. Supply the four separately distributed Turbo Pascal files
listed in `docs/build.md`; proprietary compiler binaries are not bundled.

Original game notices and credits are retained. The new repository tooling is
MIT-licensed; that grant does not relicense original game content or Borland
components. See `LICENSE.md` for the scope of each notice.
