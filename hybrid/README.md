# Experimental HUB → Cesium handoff module

This branch contains a first assembly-level handoff candidate in
`hub_cesium_handoff.asm`. It is **not yet a complete hybrid Flash App**.

## Proposed control flow

1. The combined Flash App entry point becomes `hybrid_entry_dispatch`.
2. With no one-shot marker, the entry dispatcher jumps to the original Hub
   startup routine.
3. Hub's existing startup reaches its final `JP ti.Mon`. The binary patch
   redirects that jump to `hybrid_hub_monitor_entry`.
4. The trampoline installs `hybrid_getcsc_hook` only if the GetCSC hook slot
   is free, then enters `ti.Mon`.
5. On the GetCSC post-scan event (`A=$1B`), the hook checks
   `B=ti.skGraph` and the Alpha modifier bit.
6. On a match, it sets a two-byte one-shot marker and asks TI-OS to relaunch
   the same Flash App through its external-application context path.
7. The entry dispatcher consumes the marker and jumps to Cesium's existing
   `cesium_start`. Cesium's existing CLEAR path remains unchanged and exits
   to the calculator home screen.

This avoids jumping directly from the monitor hook into Cesium's main loop.
It also avoids trying to restore Hub after Cesium exits.

## Current code in this branch

- `hybrid/hub_cesium_handoff.asm`: entry dispatcher, Hub monitor trampoline,
  GetCSC callback, and same-app relaunch routine.

## Critical integration work still required

1. Extract the Hub executable payload from `Hub_CE_5.4.0.0034.8ek` and embed
   it in the combined app while preserving all 182 Hub relocations.
2. Patch the Hub startup's final monitor jump to the trampoline.
3. Make `hybrid_entry_dispatch` the actual Flash App entry point.
4. Integrate Cesium's relocatable code and generate a single valid Flash App
   relocation table covering both payloads.
5. Verify the one-shot marker allocation. The current candidate reserves
   `ti.appData+$FE` and `ti.appData+$FF`; these bytes must be proven unused
   by the Hub payload and safe across the TI-OS context transition before
   they can be used in a release.
6. Verify Alpha-flag timing and the GetCSC callback ABI on OS 5.8.4.
7. Build and test in CEmu, then on physical hardware.

## Important limitations

- The original Hub application source is not present; only its prebuilt
  `.8ek` is available.
- The assembly module has not been assembled.
- The hook has not been executed in CEmu or on a calculator.
- Alpha state timing has not been verified on OS 5.8.4.
- The two-byte marker location is provisional.
- This branch does not yet produce an installable `.8ek`.

Do not install this module by itself. It is a development source file only.

## Required behavior retained

- Open Hub normally from APPS.
- Alpha + GRAPH launches Cesium while Hub is active.
- No ON + ENTER shortcut.
- Up and Down retain their normal Hub behavior.
- One CLEAR in Cesium exits to the home screen.
