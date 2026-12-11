# Native port approach

The port keeps the recovered gameplay in separate Free Pascal source files.
The original Turbo Pascal files and original assets remain the reference.

Existing compatibility options were checked before implementation:

- Free Pascal's TP mode preserves 16-bit Integer and short strings. Its built-in
  Graph interface is a compatibility unit with platform-specific backends.
- PTCPas supplies ptcgraph and ptccrt, with documented Windows/X11/DOS backends;
  its documented targets do not provide the native macOS backend needed here.
- SDL_bgi 3.0.4 supplies portable BGI drawing, bitmap fonts, pages, and image
  operations using SDL2, including a documented macOS build. It is selected.

Sources: https://www.freepascal.org/_new/docs/coding/port-tp/
https://www.freepascal.org/docs-html/rtl/objpas/integer.html
https://wiki.freepascal.org/PTCPas
https://sdl-bgi.sourceforge.io/

SDL_bgi is written in C, so BGICompat provides the Pascal interface. A native
adapter handles EGA palette registers, SDL event translation, and square-wave
speaker audio. SDL_bgi's drawing algorithms and fonts are reused unchanged.
Its internal pixels retain unique logical color markers; presentation translates
those markers through the current EGA palette. This retains color identity across
fade-to-black, unlike repeatedly replacing already-rendered ARGB colors.

The palette decoder follows EGALo's 200-line RGBI wiring: register bit 4 is
shared intensity, bits 3/5 are ignored, and dark yellow becomes brown. All 64
register values are checked against the original Turbo Pascal driver's readback.
See [the palette evidence](../../docs/palette.md).

The BGI image allocation wrapper retains eight-pixel row alignment: the original
title allocates for 22 pixels but captures 23, which fits the DOS allocation.
Native pixel storage must reserve that aligned capacity explicitly. Native GUI
initialization masks floating-point traps as expected by C/Cocoa libraries; this
was checked with the real macOS backend as well as headless tests.

Game records are packed with the original integer/string widths. Native pointers
and image buffer lengths use host-sized types. The item-image array allocates
all 26 elements actually loaded instead of overlapping the next global pointer.
Binary saves and assets retain their DOS formats; supported targets are little
endian. File lookup is case-insensitive within the selected asset directory.
Saves go to a separate writable directory. No original assets are rewritten.

Implementation sequence:

1. Bind the reused BGI implementation and SDL adapter, with headless contracts
   for palette restoration, page isolation, XOR blits, keyboard codes and audio.
2. Compile the complete recovered game in TP mode, removing only DOS driver and
   memory checks and making pointer/buffer/file-access adjustments explicit.
3. Check exact record layouts and original-format saves, then exercise title,
   character creation, world movement, saving, and combat in native smoke tests.
4. Document build/run commands and differences, add native CI, and verify the
   original preservation gate remains unchanged.
