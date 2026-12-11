# Licensing and notices

## Original game and reconstructed application

Vampyr: The Talisman of Invocation was created by Brian Weston and Victor Shao,
with additional contributors credited in `assets/original/VAMPYR.DOC`.
The recovered Pascal application reconstructs that game. Original game content,
artwork, text and the historical executable retain their original notices; they
are not covered by the repository tooling's MIT license.

The original distribution's licensing text is preserved unmodified in
`assets/original/VAMPYR.DOC` and copied to `licenses/game-original-notice.txt`.
That historical text contains both restrictions and public-domain terminology.
This repository preserves it rather than replacing it with a newly asserted
game license. No separate modern license grant has been bundled in this release.
Public repository availability does not itself change those notices.

## New repository tooling

`tools/release.py`, `tests/`, the Makefile and workflow/build infrastructure added
for this repository are licensed under the MIT license in
`licenses/tooling-MIT.txt`. This grant does not apply to the recovered game,
original assets, or third-party dependencies.

## Native port compatibility code

The newly written `BGICompat`, `DosCompat`, `GameFiles`,
`ports/freepascal/native/platform.c` and native build/test tools use the MIT
license in `licenses/tooling-MIT.txt`. The gameplay files in
`ports/freepascal/src/` derive from the game and retain the game notice scope.
Vendored SDL_bgi source retains its zlib license in
`ports/freepascal/vendor/sdl-bgi/LICENSE`. Its source is included unchanged.

## Third-party components

Exhume has its own MIT license in `tools/Exhume/LICENSE`. Its source is pinned and
retained unchanged. Borland compiler and graphics components remain separately
supplied dependencies and are not included in the repository or source bundle.

Free Pascal's runtime is linked into the native and WebAssembly ports under its
Library/Lesser GPL terms and static-linking exception. Native FPC 3.2.2 notices
are retained in `licenses/Free-Pascal-runtime.txt` and
`licenses/Free-Pascal-LGPL.txt`; the browser bundle includes the notices from its
pinned compiler source revision. The runtime is unmodified. Upstream compiler
and runtime source: https://www.freepascal.org/download.var.

SDL2 is distributed under its zlib license, copied from the pinned 2.32.10
distribution into native packages. Browser bundles also include the Apache 2.0 license
for `asyncify-wasm` and MIT/Apache notices for `browser_wasi_shim`, alongside the
historical game notice and scoped tooling MIT license.
