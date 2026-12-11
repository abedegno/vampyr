# WebAssembly preview

[Play the hosted preview](https://abedegno.github.io/vampyr/).

The complete shared Free Pascal gameplay compiles to **wasm32-wasip1** and runs
in a browser worker. This is a source port, with no DOS emulator. The preserved
Turbo Pascal reference and native SDL2 port remain separate and unchanged.

The browser adapter implements the BGI subset used by the game as four indexed
640×200 pages, EGA palette registers, bitmap operations and drawing primitives.
It extracts the existing 8×8 bitmap font from the pinned SDL_bgi source. It does
not compile SDL_bgi's C drawing implementation or SDL2 into the browser build.
Audio uses a Web Audio square-wave oscillator driven by the game's frequencies.

## Play locally

On macOS or Linux install Free Pascal **3.2.2**, GNU Make, Node.js **22+** and
Python **3.12+**. macOS also needs the Xcode command line tools. For example:

```sh
# macOS
brew install fpc node
# Ubuntu/Debian
# sudo apt-get install fp-compiler make nodejs npm python3

python3 ports/webassembly/bootstrap.py
python3 ports/webassembly/build.py
python3 -m http.server 8080 --directory build/webassembly/site
```

Open `http://localhost:8080/` and select **Start game**. Phones/tablets and narrow
windows show on-screen controls automatically. The **Touch controls** button
shows or hides them on any device. A hardware keyboard still works; click the
game display to restore its focus after using the page controls.
The native game controls apply: **C** to create, **J** to journey, arrows to move,
**S** to save on the overworld, and **Q**, then **Y**, to quit.

The bootstrap builds the development FPC revision and archive hash pinned in
`toolchain.lock.json`. The stable 3.2.2 compiler is only the bootstrap compiler;
it cannot build this WebAssembly target itself. Compiler source and outputs stay
under `build/webassembly-deps/`, using about 1 GB of local space. Subsequent
bootstraps reuse a matching compiler receipt. JavaScript dependencies and their
integrity hashes are pinned in `package-lock.json` and installed with `npm ci`.
No system compiler installation is replaced.

You can supply an equivalent existing toolchain via `WASM_FPC` (cross-compiler
path) and `WASM_RTL` (its `wasm32-wasip1` RTL unit directory). The automated
bootstrap is tested on macOS/Apple Silicon and Linux, not Windows build hosts.

## Browser runtime and saves

Binaryen Asyncify lets the existing blocking Pascal `ReadKey` and `Delay` calls
yield while browser events run. The Asyncify helper uses an explicitly reserved
256 KiB Pascal array instead of its default low-memory scratch area. Both
JavaScript and Wasm run without SharedArrayBuffer or special COOP/COEP headers.
The generated site can be served by ordinary static hosting, including GitHub
Pages, and fetches all runtime code from the same site. No CDN is needed at play
time. HTTP(S) hosting is required; opening `index.html` as a local file will fail.

All 49 original assets are hash-verified during the build and loaded read-only
into a WASI memory filesystem. Only `PLAYER.SAV` is writable. A successful game
save publishes the same **77-byte** record to browser localStorage. Refreshing or
closing the tab retains the last successful save on that browser and origin.
Progress after that save is not saved automatically. Moving to another origin,
clearing browser storage, or private-browsing settings can remove local saves.
Use **Export save** to keep a separate `PLAYER.SAV`; **Import save** accepts the
same format used by the DOS and native versions. Wrong-sized imports are rejected
without changing the existing save. Storage failures leave export available.

The sound checkbox controls browser output; audio starts after a user gesture.
Where supported, the page requests a media-playback audio session, so Safari on
iOS does not treat the soundtrack as silent-switch-sensitive ambient effects.
If Safari pauses audio after an interruption, turn Sound off and on to resume
the existing audio context without restarting the game.
Browser shortcuts involving Command/Alt are left available. The game display
captures arrows, DOS control letters, Enter, Escape, Backspace and Tab while
focused.

## Touch controls

- The directional pad sends one move per tap. Its **Enter / wait** key also
  confirms typed input and passes a turn where the game expects that.
- **Yes**, **No**, **Continue / Space**, **Esc** and **Backspace** handle prompts.
- Hold **+** or **−** to repeat during skill allocation; **+10** types ten plus
  presses. Repeating stops on release, cancellation, page blur, hiding the panel
  or game exit. Direction buttons do not repeat automatically.
- **Create**, **Journey**, **Enter place** and **Save / swap** are quick keys.
  **Commands & keys** contains the other commands and all letters/numbers for
  races, spells, equipment and menus. Keys retain their original contextual
  meanings: C, for example, creates at the title, casts in combat or climbs
  walls during exploration.
- For a name or numeric amount, use the **Name or amount** field and **Type text**,
  then tap **Enter / wait** when the game needs confirmation. Typing deliberately
  does not append Enter: doing so could consume an extra turn in other prompts.

Controls are outside the original picture. The display stays visible while
scrolling the portrait controls; short landscape windows use a scrolling side
panel. Touch targets are at least 44 CSS pixels. Controls are disabled before
startup and after exit. No game rules, assets or save formats are changed.

## Verification

```sh
python3 ports/webassembly/build.py
# Auto-detects local Chrome/Chromium, or set BROWSER_EXECUTABLE explicitly:
npm --prefix ports/webassembly test
# Optional WebKit audio and touch checks (requires its browser download):
node ports/webassembly/node_modules/playwright-core/cli.js install webkit
npm --prefix ports/webassembly run test:webkit
```

The browser checks exercise the actual compiled game with real keyboard events:

- Original title and assets, character creation and skill allocation.
- Movement with exact expected coordinates in the saved record.
- Saving, quitting, refreshing, resuming, moving and saving again.
- A real file download of the exact 77-byte save and importing a changed player.
- Rejection of a truncated import without replacing the valid save.
- Audio startup from a user gesture and live mute/unmute.
- Touch-only character creation, text entry, skill allocation, directional
  movement, confirmation prompts, saving and quitting in portrait/landscape.
- Single-tap safety, no implicit Enter from text entry and repeat cancellation.

The additional audio regression suite observes real PCM samples after the
game's output gain, rather than only checking oscillator settings. WebKit tests
use a touch-device profile and the actual Audio Session API, then suspend the
audio context and verify that tapping Sound resumes it. The deployment workflow
requires both Chromium and macOS WebKit audio tests to pass. These tests do not
replace checking the physical speaker and Silent switch on an iPhone/iPad.

Adapter contracts check EGA fade/restoration, XOR and DOS-aligned image capacity.
Tests deliberately use a server without cross-origin isolation headers. They
write screenshots and `verification.json` under `build/webassembly/`. Diagnostic
automation starts the same worker with fast delays and a fixed random seed;
normal play uses the game's original delays. The audio scenario uses normal
timing and browser user activation.

Gameplay smoke tests run in Chromium and a WebKit iPhone profile, including
touch controls. Full Firefox/Safari gameplay, a complete browser story
playthrough and broader browser compatibility remain additional work.
Native and browser versions use Free Pascal arithmetic/random facilities;
neither claims the DOS executable's instruction or random-stream identity.

## Source and notices

Gameplay units are compiled from `ports/freepascal/src/`, without a second copy.
Build-generated wrappers replace native linking with browser imports and omit
the native floating-point exception-mask call. A generated main program adds
only the suspension-stack allocation/export. The original source is untouched.

The generated site's `licenses/` includes the original game/tooling notices,
SDL_bgi font license, FPC runtime license/exception, Asyncify Apache license and
both licenses offered by browser_wasi_shim. The latter two runtimes are copied
from the locked npm packages; the Asyncify scratch-storage change is marked.
