# Contributing

Vampyr has two connected goals: preserve the original DOS program exactly, and
make its recovered Pascal gameplay accessible on current systems.

Please open an [issue](https://github.com/abedegno/vampyr/issues) for a reproducible
bug or a proposed gameplay change. For a bug, include the release/commit,
platform, steps, expected result and actual result. A screenshot or exported
`PLAYER.SAV` often helps; remove personal details before sharing a save.

## Get started

```sh
git clone --recurse-submodules https://github.com/abedegno/vampyr.git
cd vampyr
python3 tools/release.py verify
python3 -m unittest discover -s tests -v
```

Python 3.11+ and Git are sufficient for preservation integrity checks. See the
[native guide](ports/freepascal/README.md), [web guide](ports/webassembly/README.md)
and [original build guide](docs/build.md) for compiler dependencies and commands.

## Keep preservation and port changes distinct

- `assets/original/` is the historical reference. Do not re-encode, rename, clean
  up or replace its files, including text files and their line endings.
- `original/src/` must keep rebuilding the complete original executable exactly.
  Source changes need the full Turbo Pascal gate and reviewed recovery evidence.
  Do not update hashes simply to make an unexpected mismatch pass.
- Make portability fixes in `ports/freepascal/` and browser changes in
  `ports/webassembly/`. Describe any intentional change to game behavior.
- Keep third-party code, notices and dependency locks together. Borland compiler
  files and generated graphics objects must stay out of commits and archives.

Match the surrounding code style. Keep pull requests focused and explain the
visible behavior changed, why, and the validation performed. For native gameplay
or adapter changes run `python3 ports/freepascal/test.py`; browser changes should
also pass `npm --prefix ports/webassembly test` and `npm --prefix ports/webassembly
run test:webkit` after a fresh web build. GitHub CI runs the supported platform
matrix. A full story playthrough is still valuable additional validation.

## Adding files

The source release has an explicit inventory. After staging intended files,
regenerate it with `python3 tools/update_release_inventory.py`, then stage
`release-files.txt` and run the integrity tests again. Review the inventory diff
so private files and build outputs cannot enter a release accidentally.

## Licensing and credit

Keep historical credits and notices intact. New tooling and compatibility code
use the scoped MIT terms in [LICENSE.md](LICENSE.md). Contributing does not
relicense the original game or artwork. Use considerate, specific feedback when
reporting problems or reviewing changes.
