# Vampyr: The Talisman of Invocation

Preservation and porting monorepo for Brian Weston and Victor Shao's DOS game.
The recovered Turbo Pascal 5.5 source rebuilds the supplied version 2.0 executable
**byte for byte**, including the header and all 4,026 relocation entries.

The verified executable is **180,592 bytes** with SHA-256
`efcb03d74aa640742afbcdfdae4ac036ddd0a28d5f583e8cb25f6f534a579e95`.
TPC produces that executable directly. No executable patching is used.

## Repository layout

| Path | Contents |
| --- | --- |
| `original/src/` | Recovered, readable Turbo Pascal application source |
| `original/re/` | Exhume registries, byte-match proof, naming and state evidence |
| `original/toolchain.lock.json` | Exact compiler, library, driver, and Exhume hashes/revision |
| `original/manifest.json` | SHA-256 and size of every original game file and Pascal source |
| `assets/original/` | Complete supplied DOS distribution, preserved unchanged |
| `ports/freepascal/` | Native Free Pascal game, SDL_bgi adapter, and headless tests |
| `ports/webassembly/` | Browser WebAssembly build of the shared Pascal game |
| `docs/` | Build, data format, state semantics, and release documentation |
| `tools/Exhume/` | Pinned upstream build/recovery dependency, as a submodule |

The native Free Pascal implementation is playable and keeps its source and
build outputs separate from the byte-matching Turbo Pascal reference. Both use
the original assets. The separately released Windows Classic/Enhanced refactor
is not bundled.

## Quick start

```sh
git clone --recurse-submodules https://github.com/abedegno/vampyr.git
cd vampyr
python3 tools/release.py verify
```

Verification needs Python 3.11+ and Git. To compile, also install Node.js 18+ and
DOSBox-X, and supply the four matching Turbo Pascal files described in
[the build guide](docs/build.md). Borland tools and the generated graphics object
are not distributed in this repository.

```sh
export TP_HOME=/absolute/path/to/your/turbo-pascal-5.5
python3 tools/release.py check
```

This checks the pinned inputs, generates the graphics object from your BGI driver,
compiles all nine application units, checks 92 registered routines and their
private code, tests that a deliberate mutation is rejected, and compares every
byte of the complete rebuilt executable. Output is `build/tp/rebuild/VAMPYR.EXE`.

For just the whole-program rebuild, use `python3 tools/release.py build`.
Equivalent `make verify`, `make build`, and `make check` targets are available.

## Native Free Pascal version

Download a native preview from [Releases](https://github.com/abedegno/vampyr/releases).
Native ZIPs include SDL2 and the unchanged original assets. On Linux run
`./play.sh`; on macOS run `./vampyr`; on Windows launch `vampyr.exe`.
Linux packages target Ubuntu 24.04 or a compatible newer glibc system. macOS
packages use ad-hoc signatures and are not notarized.

Install Free Pascal, a C compiler, and SDL2 development files, then run:

```sh
python3 ports/freepascal/build.py
build/freepascal/bin/vampyr --assets assets/original
```

This runs natively, without DOSBox or Borland tools. Saves use a separate writable
user directory. [Native build/run instructions](ports/freepascal/README.md) cover
options, tests, and current platform validation. `make native-test` exercises
character creation, world/castle loading, saving, combat, quest rewards,
resurrection and ending scenarios with SDL dummy devices. A full story
playthrough remains pending; the native release is a preview.
The main branch contains the native port; `v0.1.0` remains the preservation baseline.

## Browser WebAssembly preview

[Play the browser preview](https://abedegno.github.io/vampyr/).

The shared Pascal gameplay also compiles to WebAssembly, with original assets,
browser graphics/audio and persistent DOS-compatible saves. See the
[browser build and test guide](ports/webassembly/README.md). The proof of concept
is tested through character creation, movement, saving and reloading in Chromium
and a WebKit iPhone profile. On-screen controls support keyboard-free play;
a complete browser story playthrough and other browsers remain unverified.

## Releases

```sh
python3 tools/release.py dist
```

A fresh verified build produces a self-contained source archive with the pinned
Exhume dependency, a DOS game ZIP containing all original files and the identical
rebuilt executable, a verification report, and `SHA256SUMS`. See
[releasing](docs/releasing.md) for clean-checkout verification and deterministic
packaging. GitHub's automatically generated source archives omit submodule files;
use the attached `-source.tar.gz` asset for an offline source bundle.

Play the DOS release ZIP in a DOS emulator. Extract it to a writable directory so
that `PLAYER.SAV` can be created; keep `assets/original/` unchanged.

## Recovery notes

All application routines are recovered Pascal. The standard Borland SYSTEM, CRT,
GRAPH runtime and EGAVGA driver remain toolchain dependencies. Names, record
interpretations, and comments are reconstructed; exact original spelling cannot
be established from the executable.

- [Recovered units](original/README.md)
- [File formats](docs/data-formats.md)
- [Quest, inventory, and monster state meanings](docs/state-semantics.md)
- [Recovery and provenance](docs/provenance.md)
- [Byte-match proof](original/re/rebuild-proof.json)

## Credits and licensing

Original game programming by **Brian Weston and Victor Shao**, with the other
contributors credited in the unmodified `assets/original/VAMPYR.DOC`.
Recovery/build tooling uses [Exhume](https://github.com/abedegno/Exhume).

Original notices are retained. The MIT license for newly added repository tooling
is scoped to that tooling; it does not relicense the game, its artwork, or Borland
components. See [LICENSE.md](LICENSE.md).
