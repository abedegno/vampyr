# Native Free Pascal port

A playable native port of the complete recovered game, using Free Pascal's Turbo
Pascal mode and the existing SDL_bgi 3.0.4 implementation of BGI drawing and fonts.
No DOS emulator, Borland compiler, BGI driver, or converted game assets are needed.

The port has Windows, Linux and macOS build/test workflows, including portable
packages with a pinned SDL2 runtime and original assets. The recovered DOS reference in
`original/` and its byte-matching release remain separate.

## Build

Install Free Pascal 3.2.2+, Python 3.11+, a C compiler, `ar`, and SDL2 development
files providing `sdl2-config`. All tools must target the same CPU architecture.

On macOS with Homebrew:

```sh
brew install fpc sdl2
python3 ports/freepascal/build.py
```

On Debian/Ubuntu:

```sh
sudo apt-get install fp-compiler libsdl2-dev build-essential python3
python3 ports/freepascal/build.py
```

SDL_bgi's unmodified source and license are vendored and hash-checked against
`dependencies.lock.json`; no downloads happen during compilation. Free Pascal
and SDL2 are supplied separately. The executable is
`build/freepascal/bin/vampyr` (`vampyr.exe` on Windows toolchains).

## Play

From the repository root:

```sh
build/freepascal/bin/vampyr --assets assets/original
```

The window displays the original 640 by 200 game at a default 1280 by 800 size.
It is resizable and renders through the original 16 EGA color indices. Arrow and
control keys are translated to the original DOS codes. Speaker music and effects
are synthesized as square-wave audio using the recovered note frequencies.

Choose **C** to create a character, allocate the skill points using **+**, **-**,
and **Enter**, then choose **J** to journey onward. **S** saves on the overworld.
**Q**, then **Y**, quits. The original command documentation is in
`assets/original/VAMPYR.DOC`. The game retains its original difficulty and quirks.

`PLAYER.SAV` is written to the user's application configuration directory, not
the preserved assets. To select a directory or import an existing DOS save:

```sh
build/freepascal/bin/vampyr --assets assets/original --saves /path/to/saves --mute
```

The save must be the original 77-byte format. Copy it as `PLAYER.SAV` into the
selected save directory. A wrong-sized save is rejected without overwriting it.
Closing the window quits without automatically saving; use the game's save
command first. `--help` lists the native options.

The environment variables `VAMPYR_ASSETS` and `VAMPYR_SAVES` provide directory
defaults. `VAMPYR_FAST=1` skips delays and `VAMPYR_SEED=123` makes calls to
`Randomize` deterministic, for diagnostics and tests. Neither is enabled during
normal play. `VAMPYR_TRACE=1` logs resolved file paths and replay keystrokes.

## Tests

```sh
python3 ports/freepascal/test.py
```

The tests compile the entire game and test programs, then use SDL's dummy video
and audio backends. They check:

- Exact packed save/monster/entity layouts and explicit DOS save bytes.
- All thirteen original overworld monster records and save/load round trips.
- EGA fade-to-black/restoration, active/visual pages, and XOR image operations.
- Bitmap capacity where the DOS code relies on eight-pixel BGI row rounding.
- Extended arrow keys, control keys, shifted characters, and speaker audio.
- The real title, character creation, skill allocation, exploration, save, and quit flow.
- Loading a save and entering the castle with its map and encounter records.
- A real ranged combat, victory, experience, and loot prompts.
- Truncated save rejection and preservation of all original asset hashes.
- All five quest rewards, duplicate claims, afterlife loading and resurrection.
- The complete ending animation and post-ending save, using fixture state.

Screenshots and `verification.json` are written under `build/freepascal/`.
Compile logs are retained there. Add `--window` to also open and test a real
native window (audio stays on the dummy test device). This exercises the Cocoa
backend on macOS, including the C-compatible floating-point exception settings.
These checks are not a complete story playthrough.

The diagnostic `VAMPYR_REPLAY` format uses `R` plus hex bytes for blocking input,
`P` for input visible to polling, `W` plus milliseconds to delay the next poll,
and `S` plus a BMP filename to capture the current frame. Poll input has a brief
cooldown so the game's keyboard flushes do not swallow subsequent commands.
The public test runner generates its own replay files.

## Porting decisions

See [design.md](design.md) for the existing implementations considered and the
selected adapter. The gameplay source remains in TP mode with packed records and
16-bit integers. Native pointers and image lengths use host sizes. The image
array allocates its actual 26 entries rather than overlapping another global.
The graphics adapter preserves logical palette indices through SDL_bgi's ARGB
image operations and applies the EGA palette only when presenting the frame.

DOS driver registration, real-mode memory availability checks, and floppy-drive
prompts are removed. Asset lookup is case-insensitive even on Linux; saves use a
separate writable directory. The original game files remain unchanged. The port
requires a little-endian target and rejects big-endian compilation explicitly.

A native runtime uses Free Pascal arithmetic and random-number facilities; it
is not claimed to reproduce the DOS executable's instruction or random stream.
Gameplay branches and data are retained, with the native scenarios above tested.
A complete story playthrough remains future validation work. Late-game scenarios
exercise the real recovered procedures with prepared state; they do not validate
every intervening map, encounter or route.

## Portable packages

CI uses Free Pascal 3.2.2, a native C compiler and SDL2 2.32.10 built from its
checksum-pinned source archive. On Windows it selects 64-bit FPC from Lazarus
3.8 and the matching MSYS2 MINGW64 GCC toolchain. The workflow records the exact
setup commands. Python 3.12 and CMake are required for this packaging path.

```sh
python3 ports/freepascal/runtime.py
export SDL2_PREFIX="$PWD/build/sdl2"
# Linux also needs: export LD_LIBRARY_PATH="$SDL2_PREFIX/lib"
python3 ports/freepascal/test.py
python3 ports/freepascal/package.py
```

In PowerShell use `$env:SDL2_PREFIX="$PWD/build/sdl2"` and set `CC` to your
64-bit MinGW GCC executable. Put its `ar` and `mingw32-make` on PATH.

Packages include SDL2, its license, game notices, original assets and a SHA256SUMS
inventory. The packaging gate runs the copied game from an unrelated directory,
without development library search paths. Windows drops compiler directories
from PATH. macOS library paths are rewritten relative to the executable and
binaries receive ad-hoc signatures; they are not notarized. Linux uses `play.sh`
to select the included SDL2; system libraries must be compatible with the Ubuntu
24.04 CI build. SDL2 uses the host window and audio services. Native binary byte
identity across compiler/OS versions is not claimed; the original Turbo Pascal
build retains its separate byte-match gate.

## Licensing

The gameplay files derive from the recovered game and retain its original
notices as described in the repository's `LICENSE.md`. New `BGICompat`,
`DosCompat`, `GameFiles`, native adapter, and build/test tooling are MIT-licensed.
Vendored SDL_bgi retains its own zlib license in `vendor/sdl-bgi/LICENSE`.

## Release platforms

Tagged previews build Windows x64, Linux x64/ARM64 and macOS Apple Silicon/Intel
on the corresponding GitHub runners. Each ZIP includes original assets, pinned
SDL2, notices, a test report and checksums, and is tested after relocation. Linux
SDL2 is built with X11/Wayland and ALSA/PulseAudio support; the desktop system
provides those display/audio services. Linux binaries target Ubuntu 24.04 or a
compatible newer glibc environment. macOS binaries are ad-hoc signed, not notarized.

See [release automation](../../docs/releasing.md) for source, original DOS and web
bundles and for the distinction between hosted integrity checks and the private
Turbo Pascal byte-exact compilation gate.

CI uses the official macOS FPC 3.2.2 binary distribution, verified by SHA-256
and extracted into `build/native-fpc-macos`, so Intel builds do not depend on
Homebrew bottle availability. To use the same compiler locally, run
`python3 ports/freepascal/macos_compiler.py` and prepend the printed directory to
`PATH`. No system compiler installation is changed.
