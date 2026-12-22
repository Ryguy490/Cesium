# HUB → Cesium Alpha+F5 hybrid handoff

Status: experimental assembly module and Hub payload extractor exist on the
`alpha-f5-handoff-prototype` branch. No combined Flash App has been built or
tested yet.

## Required behavior

1. Open **Hub** normally from APPS.
2. Hub's original interface runs.
3. Press **Alpha + GRAPH (F5)** inside Hub to switch to Cesium.
4. Press **CLEAR once** in Cesium to exit directly to the calculator home
   screen.
5. There is no return to Hub after Cesium exits.
6. There is no ON + ENTER shortcut. Up and Down retain normal behavior.

## Current architecture candidate

The current candidate avoids jumping directly from the GetCSC callback into
Cesium's main loop:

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

The launch routine follows the TI-OS context setup pattern used by CE Menu
Locker and CEaShell. The important difference is that the app being relaunched
is the combined Hub/Cesium Flash App, not a separate Cesium installation.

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
- Hub's final monitor jump is at code-relative offset `0x1042`, with bytes
  `C3 54 01 02` (`JP ti.Mon`).

The new `hybrid/extract_hub.py` validates these facts and extracts the Hub
code plus relocation metadata. It does not yet embed or patch the payload.

## Keyboard hook findings

The CE GetCSC hook convention used by the prototype is:

- Pre-scan callback: `A = $1A`.
- Post-scan callback: `A = $1B`, raw scan code in `B`.
- Pass-through: return `A = B` with NZ.
- Suppress/consume: return `A = 0` with Z.
- GRAPH/F5 raw scan code: `ti.skGraph = $31`.
- Alpha flag: bit `ti.shiftAlpha = 4` in `(ti.flags + ti.shiftFlags)`.

The CE Menu Locker source provides a concrete GetCSC callback and same-context
launch example. Its documented empirical hook checks cover OS 5.8.3, not the
user's OS 5.8.4. The Alpha flag must still be confirmed at the callback point
on OS 5.8.4.

## Current implementation files

- `hybrid/hub_cesium_handoff.asm`: experimental entry dispatcher, monitor
  trampoline, GetCSC detector, and same-app relaunch routine.
- `hybrid/extract_hub.py`: binary layout and relocation validator/extractor.
- `hybrid/README.md`: integration status and limitations.
- `.github/workflows/hybrid-payload-validation.yml`: payload validation
  workflow for branch/PR CI.

## Blocking work before an installable prototype

1. Integrate the extractor output into a combined Flash App build.
2. Preserve all 182 Hub relocations and add the hook/module relocations.
3. Change the Flash App entry point to the dispatcher.
4. Redirect Hub's `JP ti.Mon` at code offset `0x1042` to the monitor
   trampoline.
5. Validate the one-shot marker. The current assembly reserves
   `ti.appData+$FE` and `ti.appData+$FF` provisionally, but the include file
   documents `ti.appData` as used by OFFSCRPT/ON SCRPT. This allocation is
   **not approved for a release** until collision and persistence behavior
   across `NewContext0` is proven.
6. Assemble and inspect the generated Flash App.
7. Test Alpha-state timing, normal Hub keys, shortcut suppression, and CLEAR
   exit in CEmu with OS 5.8.4, then on physical hardware.

## Safety constraints

- Do not install the experimental module by itself.
- Do not overwrite a foreign GetCSC hook; the trampoline currently skips
  installation if the hook slot is already active.
- Do not use the provisional marker until its storage lifetime is validated.
- Do not change Cesium's existing CLEAR cleanup/exit path.
- Do not add ON + ENTER or Up/Down shortcuts.
- Do not claim a completed hybrid until the combined `.8ek` is built and
  tested.
