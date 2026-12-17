# Alpha + F5 detection for the HUB-to-Cesium handoff

Status: verified symbol research and an integration specification. This file does not claim that Alpha + F5 is already intercepted by the original Hub executable.

## Confirmed CE key definitions

The repository's `ti84pceg.inc` defines:

- `ti.skGraph = 0x31` — the raw GetCSC scan code for the GRAPH / F5 key.
- `ti.shiftFlags = 0x12` — the offset of the keyboard shift flags from `ti.flags`.
- `ti.shiftAlpha = 4` — bit 4 indicates the Alpha shift state.
- `ti.shiftFlagsLoc = 0xD00092` — absolute address of the shift flags.

The Cesium source already uses `iy = ti.flags` in its keyboard-hook paths, so a candidate detector in a compatible hook context is:

```asm
; Candidate only: must be called from a verified Hub-side key hook
; with IY pointing at ti.flags and A holding the GetCSC scan code.
hub_check_alpha_graph:
    cp  a,ti.skGraph
    ret nz
    bit ti.shiftAlpha,(iy + ti.shiftFlags)
    ret z
    jp  hub_enter_cesium
```

This is intentionally not wired into `hooks.asm`: that hook is installed by Cesium during Cesium startup, while the requested shortcut must work before Cesium starts, inside the original Hub app.

## Integration requirements

1. Identify the original Hub executable's key-reading path and determine whether it calls `GetCSC`, `GetKey`, or a wrapper.
2. Verify the hook calling convention and confirm that `IY` points to `ti.flags` at the interception point. Do not assume the Cesium hook's register contract applies to Hub.
3. Verify that the Alpha flag remains set when the GRAPH scan code reaches the interception point on OS 5.8.4. If Hub consumes or clears Alpha before then, detect the modifier from the physical keyboard matrix instead.
4. Intercept only the GRAPH event while Alpha is active. All other key events must continue through Hub's normal handler.
5. Replace the candidate `hub_enter_cesium` target with a validated in-process transition that initializes the runtime state Cesium requires. A direct jump to `cesium_start` is not yet proven safe.
6. Assemble and test the combined Flash App before calling the feature implemented.

## Required user behavior

- APPS, then HUB's assigned number: start the normal TI Hub interface.
- Alpha + F5 inside Hub: switch to Cesium without launching HUB again through the Apps menu.
- No ON + ENTER shortcut.
- Up + Down never launches Cesium.

## Why this is not yet a working shortcut

The supplied Hub `.8ek` binary is a prebuilt TI Flash App. The source repository does not contain the original Hub source, and the binary's key polling routine has not yet been mapped to a safe patch point. Adding a Cesium-side GetCSC hook alone cannot intercept keys while the original Hub program is running.

No executable code is changed by this research note. The next implementation step is to map the Hub binary's key handling and the Cesium startup/cleanup state, then integrate the detector at the correct Hub-side point.
