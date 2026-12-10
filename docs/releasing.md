# Releasing

Version 0.1.0 is the published recovered Turbo Pascal baseline. The main branch
now also contains the native port under `ports/freepascal/`. Filenames below
describe the published baseline; current development archives use the value in
`VERSION`. Native binaries are built separately using the port build script.

## Build and package

Start with a clean recursive clone, set `TP_HOME` as described in `build.md`, and
run:

```sh
python3 tools/release.py verify
python3 -m unittest discover -s tests -v
python3 tools/release.py dist
```

`dist` performs the full routine and mutation gate, checks complete executable
identity, and creates:

- `dist/vampyr-0.1.0-source.tar.gz`: source, all original files, documentation,
  recovery evidence, and the complete pinned Exhume dependency.
- `dist/vampyr-0.1.0-dos.zip`: all 49 files from the original game distribution,
  with `VAMPYR.EXE` taken from the byte-identical fresh build.
- `dist/verification.json`: the executable, manifest, toolchain-lock and dependency
  identifiers used for this build.
- `dist/SHA256SUMS`: SHA-256 values of those three artifacts.

The source archive excludes Git databases, local analyses, the Windows refactor,
Borland tools/libraries, generated objects, saves, and build outputs. Its inventory
is `release-files.txt`. It includes an `UPSTREAM_REVISION` marker in the vendored
Exhume directory so dependency validation also works without Git metadata.

Packaging uses sorted paths, fixed timestamps and modes, and no local user/group
names. Repeated packaging with the same files and Python/zlib implementation is
byte-identical. ZIP/gzip compression can differ between Python/zlib versions;
executable byte identity is checked independently of archive compression.

## Clean source archive check

Extract the source archive into an empty directory and rerun:

```sh
python3 tools/release.py verify
python3 tools/release.py check --toolchain /absolute/path/to/your/toolchain
```

It must reproduce the full reference executable. This exercises the shipped
source bundle without relying on any earlier build directories or generated OBJ.

## Publishing

For native releases, run the matrix in `.github/workflows/native.yml`. Each job
builds pinned SDL2, runs the native scenarios, tests a relocated package and
uploads a ZIP. See `ports/freepascal/README.md` for local reproduction. Download
the artifacts from the workflow run on the tagged commit and attach them with
the preservation source/DOS archives and their reports. Regenerate the external
`SHA256SUMS` to cover all release assets. The per-package inventory covers its
executable, bundled runtime, original assets and notices.

Version 0.2.0 is a native preview and should be marked as a GitHub prerelease
until a complete story playthrough has been validated. Fixture scenarios cover
quest rewards, resurrection and ending, but do not replace a full playthrough.

Tag the reviewed commit as `v0.1.0` and attach the four artifacts to its GitHub
release. The public repository and initial release are under
`https://github.com/abedegno/vampyr`.

GitHub's automatic source archives do not include submodule content. The attached
self-contained source archive is the reproducible release source bundle.

For later source changes, regenerate the reviewed source manifest and proof only
after a full byte-match check. Do not update an asset hash to accommodate an
accidental edit: the original asset directory is the preserved reference. The
Free Pascal implementation should document any intended behavioral divergence.
