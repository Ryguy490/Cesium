# HUB

HUB is a customized shell for the TI-84 Plus CE / TI-83 Premium CE calculators.
It is based on Cesium by Matt "MateoConLechuga" Waltz.

## Launching

Install HUB with the supplied installer program. After installation, launch it
from the calculator's APPS menu.

The previous Up + Down launch shortcut is removed. Up and Down retain their
normal key behavior and do not launch Cesium. The old ON + ENTER launch
shortcut is also not part of the current design.

## Keyboard shortcuts

These existing ON-key shortcuts remain available inside HUB:

| Combination | Action |
|---|---|
| ON + STAT | Password-protect wake |
| ON + GRAPH | Show labels |
| ON + 8 | Back up RAM |
| ON + 5 | Remove the latest RAM backup |
| ON + 2 | Restore RAM from the latest backup |
| ON + STO→ | Activate inverted colors |
| ON + LN | Restore normal colors |

**Planned, not yet implemented:** Alpha + F5 (GRAPH) is the intended in-app
handoff from the original TI Hub interface to the Cesium interface. It must
work only while the Hub interface is active. See
[HYBRID_LAUNCH_DESIGN.md](HYBRID_LAUNCH_DESIGN.md) and
[HUB_ALPHA_F5_DETECTION.md](HUB_ALPHA_F5_DETECTION.md) for the current
investigation and known blockers.

## Building

The assembly sources and support includes are kept in the repository root.
Install fasmg and make sure fasmg and convbin are available on your PATH.

Build all supported installer languages with:

    make -j

Build the compressed release package with:

    make release

The release archive is written to build/hub.zip. Generated build files stay
inside build/ and should not be committed.

## Repository layout

- Assembly files and include files: application and assembler support source.
- Makefile: multi-language build and release packaging.
- Hub_CE_5.4.0.0034.8ek: original TI Hub Flash App binary used for static
  reverse-engineering; it is not a built HUB release.
- HYBRID_LAUNCH_DESIGN.md and HUB_ALPHA_F5_DETECTION.md: handoff research
  and implementation requirements.
- creating_icons.md: documentation for program icons and descriptions.
- license: project license information.

## Credits and license

HUB is based on Cesium by Matt "MateoConLechuga" Waltz and retains its BSD
3-Clause license and required copyright notices.
