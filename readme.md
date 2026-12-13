# HUB

HUB is a customized shell for the TI-84 Plus CE / TI-83 Premium CE calculators.

Install HUB by running the `HUB` installer program. This creates the HUB
application, which appears in the calculator's `apps` menu.

## Launch shortcut

HUB can be launched from outside the application by holding **Up and Down
together**. The two arrow keys continue to work normally when pressed
individually.

The previous `ON` + `PRGM` launch shortcut has been removed. The other
existing `ON` shortcuts remain available for their separate functions:

| Combination | Action |
|---|---|
| `ON` + `STAT` | Password-protect wake |
| `ON` + `GRAPH` | Open label jumper in TI-Basic Editor |
| `ON` + `8` | Back up RAM |
| `ON` + `5` | Remove latest RAM backup |
| `ON` + `2` | Restore RAM from latest backup |
| `ON` + `STO→` | Activate inverted colors |
| `ON` + `LN` | Restore normal colors |

## Building

The source files are in the repository root. Install
[fasmg](https://flatassembler.net/download.php) and make sure `fasmg` and
`convbin` are available on your PATH.

Build all supported installer languages with:

```sh
make -j
```

Build the compressed release package with:

```sh
make release
```

The release archive is written to `build/hub.zip`.

## Credits and license

HUB is based on Cesium by Matt "MateoConLechuga" Waltz and retains its BSD
3-Clause license and required copyright notices.