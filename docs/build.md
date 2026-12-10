# Reproducing the DOS executable

## Requirements

- Python 3.11 or later, including its standard library. No pip packages are required.
- Git, with the pinned `tools/Exhume` submodule initialized, or the self-contained
  source release archive which already includes it.
- Node.js 18 or later.
- DOSBox-X on PATH. Set `EXHUME_DOSBOX_X` if its executable is elsewhere.
- The exact Turbo Pascal 5.5 files below, supplied separately.

The wrapper explicitly selects Exhume's headless DOSBox-X backend. The verified
local release build uses macOS; other hosts with these prerequisites can run the
same workflow. No other host platform is claimed tested by this release.

## Compiler inputs

Put the following four files into a directory outside Git, and set `TP_HOME` to
its absolute path. The lock file supplies the complete SHA-256 values.

| File | Role |
| --- | --- |
| TPC.EXE | Turbo Pascal 5.5 command-line compiler |
| TURBO.TPL | Matching runtime unit library |
| GRAPH.TPU | Matching Borland Graph unit |
| EGAVGA.BGI | Matching EGA/VGA graphics driver |

These come from the matching installed Turbo Pascal 5.5 distribution. If your
installation stores graphics or units in archives/libraries, extract them using
its supplied installation/library tools first. Files from Turbo Pascal 5.0 or
6.0 are not substitutes. A version label alone is insufficient: every required
file must match `original/toolchain.lock.json`.

The original recovery used the user-supplied Turbo Pascal 5.5 disk distribution.
Compiler installers, libraries, and driver binaries are not included in this
repository or source archives. No compiler downloads happen during a build.

`EGAVGA.OBJ` is generated locally from the locked BGI driver. The Python OMF
writer produces the same object bytes as Borland's BINOBJ conversion, verified
by the locked SHA-256. There are no recovered application machine-code blobs.
The generated object is ignored by Git and omitted from source releases.

## Commands

Run these from the monorepo root:

```sh
git submodule update --init --recursive
export TP_HOME=/absolute/path/to/your/turbo-pascal-5.5
python3 tools/release.py doctor
python3 tools/release.py check
```

`doctor` verifies the original files, Pascal source, tool dependency revision,
compiler inputs, Node.js, and DOSBox-X. `check` performs the full Exhume routine
gate and mutation test, then independently compares the complete EXE as bytes.
The independent comparison includes the MZ header, not just loaded code.

For the faster full-program compile/compare without the routine gate:

```sh
python3 tools/release.py build
```

You can use `--toolchain /absolute/path` instead of setting `TP_HOME`. All working
directories are under `build/`. The executable is `build/tp/rebuild/VAMPYR.EXE`;
`build/release/verification.json` records the current input and executable hashes.

The configuration in `exhume.toml` points to `original/src/`, the shared reference
in `assets/original/`, and the registries in `original/re/`. It pins no accepted
byte differences. The memory directive, unit order, parameter modes and record
views in the source are necessary for the exact rebuild.

## Validation without the proprietary compiler

```sh
python3 tools/release.py verify
python3 -m unittest discover -s tests -v
python3 tools/release.py source
```

These verify the preserved files and source hashes and exercise the release
packager. They do not compile Pascal. GitHub-hosted CI runs these checks. A full
compiler gate requires the separately supplied toolchain; the manual rebuild
workflow uses a self-hosted runner with those files already installed.
