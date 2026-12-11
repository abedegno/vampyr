# Vampyr: The Talisman of Invocation

**A recovered DOS role-playing game, playable again in your browser and on current PCs.**

Brian Weston and Victor Shao's original Pascal game has been reconstructed from
its executable. The recovered Turbo Pascal 5.5 source rebuilds the complete
supplied version 2.0 executable **byte for byte**. A shared Free Pascal port brings
the original gameplay and assets to Windows, macOS, Linux and WebAssembly.

**[Play in your browser](https://abedegno.github.io/vampyr/)** ·
**[Download v0.3.0](https://github.com/abedegno/vampyr/releases/tag/v0.3.0)** ·
[Build from source](#build-from-source) · [Report a bug](https://github.com/abedegno/vampyr/issues/new/choose)

[![Preservation](https://github.com/abedegno/vampyr/actions/workflows/verify.yml/badge.svg?branch=main)](https://github.com/abedegno/vampyr/actions/workflows/verify.yml)
[![Native builds](https://github.com/abedegno/vampyr/actions/workflows/native.yml/badge.svg?branch=main)](https://github.com/abedegno/vampyr/actions/workflows/native.yml)
[![WebAssembly](https://github.com/abedegno/vampyr/actions/workflows/web.yml/badge.svg?branch=main)](https://github.com/abedegno/vampyr/actions/workflows/web.yml)

![Vampyr title menu, rendered by the recovered Pascal game](docs/images/title.png)

## Play

The [browser version](https://abedegno.github.io/vampyr/) needs no installation.
Tap **Start game** to enable sound. Keyboard and on-screen touch controls work on
phones and tablets, including iPhone/iPad Safari. Progress is stored in that
browser when you save in the game; use **Export save** to keep a backup. Import
and export use the original 77-byte DOS `PLAYER.SAV` format.

| Download | Start after extracting |
| --- | --- |
| [Windows x64](https://github.com/abedegno/vampyr/releases/download/v0.3.0/vampyr-0.3.0-windows-x86_64.zip) | Launch `vampyr.exe` |
| [macOS Apple Silicon](https://github.com/abedegno/vampyr/releases/download/v0.3.0/vampyr-0.3.0-darwin-arm64.zip) | Run `./vampyr` in Terminal |
| [macOS Intel](https://github.com/abedegno/vampyr/releases/download/v0.3.0/vampyr-0.3.0-darwin-x86_64.zip) | Run `./vampyr` in Terminal |
| [Linux x64](https://github.com/abedegno/vampyr/releases/download/v0.3.0/vampyr-0.3.0-linux-x86_64.zip) | Run `./play.sh` |
| [Linux ARM64](https://github.com/abedegno/vampyr/releases/download/v0.3.0/vampyr-0.3.0-linux-arm64.zip) | Run `./play.sh` |
| [Original DOS game](https://github.com/abedegno/vampyr/releases/download/v0.3.0/vampyr-0.3.0-dos.zip) | Run `VAMPYR.EXE` in a DOS emulator |
| [Offline web bundle](https://github.com/abedegno/vampyr/releases/download/v0.3.0/vampyr-0.3.0-web.zip) | Serve with `python3 -m http.server 8080` |

Native ZIPs include SDL2, original assets and notices. Saves go into a separate
writable user directory (`--saves DIRECTORY` overrides it). Linux builds target
Ubuntu 24.04 or compatible newer glibc systems. macOS binaries have ad-hoc
signatures and are not notarized; macOS may require approval in Privacy & Security.
For game instructions, see the original [VAMPYR.DOC](assets/original/VAMPYR.DOC).
Checksums and verification reports accompany [each release](https://github.com/abedegno/vampyr/releases).

**Controls:** **C** create · **J** journey · **arrows** move · **+ / − / Enter**
allocate skills · **S** save · **Q**, then **Y** quit. Context matters: follow the
game's prompts. Touch controls include movement, replies, commands and name entry.

![Exploring Quilinor with the original graphics and game data](docs/images/gameplay.png)

<details>
<summary>Touch controls on a phone</summary>

![The running game with on-screen movement and prompt controls](docs/images/touch-controls.png)

</details>

## Project status

The DOS preservation baseline is byte-exact. Native and browser releases are
**playable previews**: automated scenarios cover creation, exploration, saves,
combat, quest rewards, death/resurrection and the ending, but a complete story
playthrough is still pending. Browser tests cover Chromium and an iPhone-profile
WebKit, including real audio samples and touch-only play; other browser engines
have not been fully validated. Native random streams are not claimed to match DOS.

The original assets and recovered Turbo Pascal source stay separate from the
ports. The separately released Windows Classic/Enhanced refactor is not bundled.
See [the changelog](CHANGELOG.md) and [release notes](RELEASE_NOTES.md).

## Build from source

```sh
git clone --recurse-submodules https://github.com/abedegno/vampyr.git
cd vampyr
python3 tools/release.py verify
python3 -m unittest discover -s tests -v
```

Integrity checks require Python 3.11+ and Git; no proprietary compiler is needed.

| Target | Guide | Build command |
| --- | --- | --- |
| Native Free Pascal | [Dependencies, run options and tests](ports/freepascal/README.md) | `python3 ports/freepascal/build.py` |
| WebAssembly | [Pinned compiler bootstrap and browser tests](ports/webassembly/README.md) | `python3 ports/webassembly/bootstrap.py`, then `python3 ports/webassembly/build.py` |
| Original Turbo Pascal | [Pinned private toolchain and byte-match checks](docs/build.md) | `python3 tools/release.py check` |

Native compilation uses Free Pascal 3.2.2, a C compiler and SDL2. The release path
builds pinned SDL2 2.32.10 with `python3 ports/freepascal/runtime.py`; set
`SDL2_PREFIX` to `build/sdl2` as described in the native guide. The browser build
bootstraps a pinned Wasm-capable Free Pascal revision and locked npm tools.
Borland tools and generated graphics objects are not distributed.

CI tests Windows x64, Linux x64/ARM64 and macOS Apple Silicon/Intel packages,
including running from a relocated directory. Web deployment waits for Chromium
and WebKit tests. Tagged releases use the same workflows and publish validated
packages, complete source and checksums. Hosted CI verifies original file
integrity; fresh Turbo Pascal compilation requires a privately supplied compiler.
See [the release process](docs/releasing.md).

## Preservation and source

| Path | Contents |
| --- | --- |
| [`original/src/`](original/src/) | Recovered readable Turbo Pascal application source |
| [`original/re/`](original/re/) | Exhume registries, byte-match proof and recovery evidence |
| [`assets/original/`](assets/original/) | Complete unchanged original DOS distribution |
| [`ports/freepascal/`](ports/freepascal/) | Shared Pascal gameplay and native SDL2 adapter |
| [`ports/webassembly/`](ports/webassembly/) | Wasm build, browser graphics, audio and touch controls |
| [`docs/`](docs/) | Build guides, provenance, file formats and state meanings |
| [`tools/Exhume/`](tools/Exhume/) | Pinned recovery/build dependency |

The original compiler produces the **180,592-byte** reference executable directly,
including its header and all **4,026 relocation entries**, without executable
patching. Its SHA-256 is
`efcb03d74aa640742afbcdfdae4ac036ddd0a28d5f583e8cb25f6f534a579e95`.

All application routines are recovered Pascal. Names and comments are
reconstructed; the original spelling cannot be established from the executable.
Borland SYSTEM, CRT, GRAPH and the EGA driver remain original-build dependencies.

[Recovery and provenance](docs/provenance.md) ·
[Byte-match proof](original/re/rebuild-proof.json) ·
[Recovered units](original/README.md) ·
[File formats](docs/data-formats.md) ·
[State semantics](docs/state-semantics.md) ·
[Original EGA color measurements](docs/palette.md)

Use the release's **`-source.tar.gz`** for a complete offline source bundle;
GitHub's automatic source archives omit the Exhume submodule.

## Contribute

Bug reports, full playthrough reports, portability fixes and recovery research
are welcome. Start with [CONTRIBUTING.md](CONTRIBUTING.md) and the
[issue templates](https://github.com/abedegno/vampyr/issues/new/choose). Keep the
historical reference files byte-exact and make portability changes in the ports.

## Credits and licensing

Original programming by **Brian Weston & Victor Shao**, with other contributors
credited in the unmodified [VAMPYR.DOC](assets/original/VAMPYR.DOC). Recovery uses
[Exhume](https://github.com/abedegno/Exhume); native graphics use SDL2 and SDL_bgi.

Historical game notices are preserved. New tooling and compatibility code use
scoped MIT terms; that license does not relicense the game, artwork or Borland
components. Dependency notices ship with the builds. See [LICENSE.md](LICENSE.md).
