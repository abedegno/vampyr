# Releasing

`VERSION` is shared by native, source, DOS and browser packages. Releases of the
ports are previews until a complete story playthrough has been validated.
Historical tags and release assets should remain immutable.

## Automated public release

1. Update `VERSION`, `CHANGELOG.md`, `RELEASE_NOTES.md` and README download links.
2. Stage intended files, run `python3 tools/update_release_inventory.py`, review
   `release-files.txt`, and stage its update.
3. Run integrity tests and the relevant native/browser checks. Merge to `main`
   and wait for its GitHub Actions checks.
4. Tag that commit with the exact version (for example `git tag -a v0.3.0 -m
   'Vampyr 0.3.0 preview'`) and push the tag.

[The release workflow](../.github/workflows/release.yml) checks the tag against
`VERSION`, then runs the preservation, five-platform native and Chromium/WebKit
workflows. Only after all pass does it validate and publish a GitHub prerelease:

| Asset | Contents |
| --- | --- |
| `vampyr-VERSION-windows-x86_64.zip` | Windows x64 game, SDL2 and original assets |
| `vampyr-VERSION-linux-x86_64.zip` | Linux x64 game, SDL2 and original assets |
| `vampyr-VERSION-linux-arm64.zip` | Linux ARM64 game, SDL2 and original assets |
| `vampyr-VERSION-darwin-arm64.zip` | Apple Silicon macOS game, SDL2 and original assets |
| `vampyr-VERSION-darwin-x86_64.zip` | Intel macOS game, SDL2 and original assets |
| `vampyr-VERSION-web.zip` | Tested static web site; serve over HTTP, not `file://` |
| `vampyr-VERSION-source.tar.gz` | Complete source, assets, docs and pinned Exhume dependency |
| `vampyr-VERSION-dos.zip` | All 49 preserved original DOS distribution files |
| `verification.json` | Commit, dependency and integrity identifiers; browser test results |
| `SHA256SUMS` | SHA-256 for every other release asset |

Each native ZIP also contains its test report and complete internal checksum
inventory. The assembly gate rejects wrong-platform reports, missing or altered
files and changed original assets. Downloaded binaries are built and relocation
tested on their target CI platform. Native binary identity across different
hosts/compilers is not claimed.

Hosted CI checks preserved source/assets against their recorded hashes. **It does
not compile with proprietary Turbo Pascal tools.** Its DOS ZIP contains the
verified historical executable; the separate procedure below demonstrates a
fresh byte-identical rebuild. The report distinguishes these two checks.

GitHub's automatic source archives omit submodules. Use the attached source
`tar.gz` for a self-contained offline source bundle. Its inventory excludes Git
metadata, private tools, saves, generated objects and build outputs. Archive
paths are sorted and timestamps fixed. Compression may differ across Python/zlib
versions; executable identity is checked independently.

## Full original rebuild with a privately supplied compiler

Start with a clean recursive clone or extract the complete source archive. Supply
the four pinned Turbo Pascal 5.5 files as described in [build.md](build.md), then:

```sh
export TP_HOME=/absolute/path/to/turbo-pascal-5.5
python3 tools/release.py verify
python3 -m unittest discover -s tests -v
python3 tools/release.py dist
```

This runs the full routine/mutation gate and compares every byte of the complete
rebuilt executable. It produces a source archive, DOS ZIP with the fresh identical
executable, verification report and checksums in `dist/`. The executable must be
180,592 bytes with SHA-256
`efcb03d74aa640742afbcdfdae4ac036ddd0a28d5f583e8cb25f6f534a579e95`.

The manual [Turbo Pascal workflow](../.github/workflows/rebuild.yml) runs this
procedure only on a separately configured self-hosted runner labelled `tp55`,
with `TP_HOME` outside its checkout. It is not a prerequisite for the hosted
matrix and no compiler files are uploaded.

## Deployment and recovery

Pushes affecting the web build on `main` build and test Chromium and WebKit before
publishing to GitHub Pages. Pull requests run tests without deploying. Tagged
release builds produce the downloadable site without overwriting Pages.

If a release build fails, fix the failure on `main` before creating a new version.
A failed publish before any release exists can be rerun for the same tag; never
replace already published assets silently. Verify downloads with `sha256sum -c
SHA256SUMS` on Linux or `shasum -a 256 -c SHA256SUMS` on macOS.

To reproduce release assembly locally, download the named artifacts from the
same tagged workflow run (preserving one directory per artifact), then run:

```sh
python3 tools/package_release.py --artifacts build/release-artifacts \
  --output dist/release --tag v0.3.0
```

Use an empty output directory. Original-source changes require a fresh full
byte-match check and reviewed proof; never update asset hashes to hide an edit.
