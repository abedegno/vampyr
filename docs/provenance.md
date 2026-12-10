# Provenance

The preservation target is the supplied DOS version 2.0 distribution in
`assets/original/`. All 49 supplied non-hidden files are retained unchanged,
including `VAMPYR.EXE`, its documentation and notices. `original/manifest.json`
records each size and SHA-256. Local Finder metadata is not game content.

The recovered application source is in `original/src/`. It compiles with the
pinned Turbo Pascal 5.5 compiler and standard runtime/graphics dependencies to the
entire original executable, including its header and relocations. Identifier
names and comments are descriptive inferences from the program and files, not
original debug symbols or claims of verbatim recovered source text.

The Windows Classic/Enhanced refactor was used as supporting evidence, especially
its sound asset names and retained runtime type information. It is not the DOS
reconstruction's source, asset donor, or compiler. Its binaries and artwork are
not included. The comparisons in `original/re/refactor-data-comparison.json`
record that Classic's 45 data files include 43 byte-identical originals and two
changed scroll graphics. Enhanced map cell layouts correspond through storage
transposition and one-to-one tile remapping.

The pinned Exhume revision is recorded in `original/toolchain.lock.json` and the
Git submodule. Upstream is https://github.com/abedegno/Exhume. Exhume's own MIT
license is included with the dependency.

The Borland compiler, unit libraries, graphics driver, and generated object are
separately supplied build dependencies. Their hashes are recorded, not their
bytes. The original distributed executable naturally contains its linked runtime
and driver as it did in the historical release.

Historical game notices are retained in the original files and
`licenses/game-original-notice.txt`. The separately obtained Windows refactor
includes an all-rights-reserved notice; that package is not redistributed here.
No blanket MIT licensing claim is made for original game content or the recovered
application. The MIT license in this repository covers newly added release and
verification tooling only.
