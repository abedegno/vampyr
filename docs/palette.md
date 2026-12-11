# Vampyr's 200-line palette

The game explicitly initializes BGI driver 3, mode 0: EGALo, 640×200, BIOS mode
0Eh. Its palette-register values use the 200-line RGBI interpretation, rather
than the independent red/green/blue intensity signals used in 350-line modes.

Bits 0–2 select blue, green and red. Bit 4 adds intensity to all three channels.
Bits 3 and 5 are ignored. Dark yellow is corrected to brown. The canonical
initial palette is therefore `0..7,16..23`, not the 350-line sequence
`0..5,20,7,56..63`.

This matters to the game's original palette calls:

| Palette value | EGALo output | Use in the game |
| --- | --- | --- |
| 6 | `#AA5500` brown | Default brown entry |
| 22 | `#FFFF55` yellow | Title parchment |
| 23 | `#FFFFFF` white | Title lettering/parchment |
| 24 | `#555555` dark grey | First bright entry in the fade-in |
| 25–31 | Remaining bright RGBI colours | Remaining fade-in entries |

The initial native and browser adapters incorrectly decoded these register
values as 350-line 64-colour RGB. The original Pascal palette calls and game
assets were correct and remain unchanged.

## Original-driver oracle

`ports/freepascal/tests/PALPROBE.PAS` is a separate diagnostic program for Turbo
Pascal 5.5 and the stock EGAVGA.BGI driver. It initializes the same mode as the
game, applies each of the 64 `SetPalette` inputs, and records the BIOS attribute
register and VGA DAC readback. The resulting fixture is
`ports/freepascal/tests/ega200-palette.csv`. Its first line confirms BIOS mode
14 (0Eh); RGB components are six-bit DAC values, converted by the tests with
`component * 255 / 63`.

The fixture was captured in DOSBox-X's default VGA-compatible configuration,
using the compiler, GRAPH.TPU and driver pinned in `original/toolchain.lock.json`.
It contains readback from the original driver, independent of either port's
colour-conversion implementation.

To reproduce, copy `PALPROBE.PAS` to a writable DOS working directory, mount that
directory as C: and the four-file Turbo Pascal toolchain directory as T:, then
run inside DOSBox-X:

```text
C:
T:\TPC.EXE PALPROBE.PAS /UT:\
PALPROBE.EXE
```

The program writes `PALETTE.CSV` in C:. Both the native adapter contracts and
browser tests compare every palette input against that fixture. The browser
also checks that its rendered title uses only colours available in EGALo.

The mode-dependent interpretation is also documented in
[Cosmodoc's EGA palette description](https://cosmodoc.org/topics/ega-functions/#SetPaletteRegister).
The DOS oracle and original mode selection determine the adapters' behaviour;
the colours are not fitted to a resized or JPEG-compressed screenshot.
