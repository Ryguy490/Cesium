# HUB → Cesium Alpha+F5 hybrid handoff

Status: **combined installer builds, passes relocation verification, and passes an end-to-end CEmu smoke test on OS 5.3.1**. It has not yet been tested on OS 5.8.4 or physical hardware.

## Required behavior

1. Open **Hub** normally from APPS.
2. Hub's original interface runs.
3. Press **Alpha + GRAPH (F5)** inside Hub to switch to Cesium.
4. Press **CLEAR once** in Cesium to exit directly to the calculator home
   screen.
5. There is no return to Hub after Cesium exits.
6. There is no ON + ENTER shortcut. Up and Down retain normal behavior.

## Implemented architecture

```text
Combined Flash App entry
  ├─ no one-shot marker → original Hub startup
  │    └─ install GetCSC hook immediately before ti.Mon
  │         └─ Hub monitor
  │              └─ Alpha + GRAPH → set one-shot marker
  │                   └─ TI-OS relaunches the same Flash App
  └─ one-shot marker → consume marker → cesium_start
       └─ Cesium runs normally
            └─ CLEAR → existing exit_full → home screen
```

This avoids jumping directly from the GetCSC callback into Cesium's main loop.
The second app entry is a normal TI-OS Flash App launch, so Cesium starts from
its expected application context.

## Confirmed Hub binary layout

Input file: `Hub_CE_5.4.0.0034.8ek`

- TI Flash App signature: `**TIFL**`.
- Embedded eZ8 executable header: file offset `334` (`0x14E`).
- Code offset in executable header: `0x46E`.
- Data offset: `0x1738`.
- Code segment length: `4810` bytes.
- Execution entry offset: `0x46E`.
- Relocation table begins at executable-header offset `0x2A`.
- There are exactly **182** six-byte relocation records.
- First relocation: code hole `0x0001` → target `0x0EEF`.
- Second relocation: code hole `0x0005` → target `0x0017`.
- Hub's final monitor jump is at code-relative offset `0x1044`, with bytes
  `C3 54 01 02` (`JP ti.Mon`).

## Keyboard hook findings

The GetCSC hook convention used by the prototype is:

- Pre-scan callback: `A = $1A`.
- Post-scan callback: `A = $1B`, raw scan code in `B`.
- Pass-through: return `A = B` with NZ.
- GRAPH/F5 raw scan code: `ti.skGraph = $31`.
- Alpha flag: bit `ti.shiftAlpha = 4` in `(ti.flags + ti.shiftFlags)`.

The CE Menu Locker source provides a concrete GetCSC callback and same-context
launch example. Its empirical hook checks cover OS 5.8.3, not OS 5.8.4. Alpha
flag timing must still be confirmed on OS 5.8.4.

## Combined app build

The new `make hybrid` target:
1. Extracts the Hub code segment and its 182 relocation records.
2. Emits the Hub payload using `@ez80.word` at each original relocation site.
3. Patches Hub's `JP ti.Mon` operand to the hook trampoline.
4. Builds Cesium into the same Flash App.
5. Runs a binary verifier against the generated installer.

Latest successful CI verification:
- Combined Flash App name: `Hub`.
- Combined app relocation records: **294**.
- Original Hub relocation records found: **182 / 182**.
- Hub monitor jump patched to the trampoline.
- CEmu smoke test on OS 5.3.1: 4/4 screen-state checks passed (installer complete, Hub monitor, Cesium after Alpha+GRAPH, home after CLEAR).
- Installer outputs: `hub_hybrid.8xp` and `hub_hybrid.zx0.8xp`.

## Remaining runtime blockers

1. Repeat the Alpha flag and full handoff test on OS 5.8.4. The supplied ROM archive contains OS 5.3.1, not 5.8.4.
2. Verify the one-shot marker at `ti.appData+$FE` and `ti.appData+$FF`
   persists across the TI-OS context transition. These bytes are provisional:
   the include file documents `ti.appData` as used by OFFSCRPT/ON SCRPT.
3. Test the complete APPS → Hub → Alpha+GRAPH → Cesium → CLEAR → home flow in
   CEmu and on physical hardware.
4. Confirm normal Hub keys, including Up and Down, remain unaffected.

## Safety constraints

- Do not install the experimental module by itself.
- Do not overwrite a foreign GetCSC hook.
- Do not treat the marker allocation as release-safe until tested.
- Do not change Cesium's existing CLEAR cleanup/exit path.
- Do not merge this draft PR until runtime tests pass.
