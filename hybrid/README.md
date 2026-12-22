# HUB → Cesium Alpha+F5 hybrid

Status: **a combined experimental installer now builds successfully in CI**.
The build verifier confirms the Hub payload and all 182 original Hub
relocations are present in the combined Flash App. The end-to-end CEmu smoke
test passes on the supplied OS 5.3.1 ROM. OS 5.8.4 and physical hardware still
need testing.

## Expected behavior

1. Open **Hub** normally from APPS.
2. At Hub's original startup prompt, press **PRGM** to continue into its interface.
3. Press **Alpha + GRAPH (F5)** inside Hub to switch to Cesium.
4. Press **CLEAR once** in Cesium to exit directly to the calculator home
   screen.
5. There is no return to Hub after Cesium exits.
6. There is no ON + ENTER shortcut. Up and Down retain normal behavior.

## Build

From the repository root, with the CEdev v14.2 assembler tools installed:

```sh
make hybrid
```

Outputs:
- `build/hybrid/hub_hybrid.8xp`: installer program.
- `build/hybrid/hub_hybrid.zx0.8xp`: ZX0-compressed installer program.

The installer creates the Flash App named `Hub`. The existing Hub Flash App must be deleted first; the installer deliberately refuses to overwrite an installed app with the same name. Keep the original `.8ek` file if you want a rollback path. The CI artifact also includes
the extracted Hub payload and relocation metadata for inspection.

## Current implementation

- `hybrid/hub_cesium_handoff.asm`: entry dispatcher, Hub monitor trampoline,
  GetCSC detector, and same-app relaunch routine.
- `hybrid/cesium_hybrid.asm`: combined Flash App assembly, including original
  Hub code and Cesium's existing runtime.
- `hybrid/extract_hub.py`: validates and extracts the original Hub code,
  then emits assembly that uses `@ez80.word` at every Hub relocation site.
- `hybrid/verify_hybrid.py`: verifies the built app contains all 182 Hub
  relocations and the patched monitor trampoline.
- `hybrid/relocation_syntax_test.asm`: checks the assembler relocation path.
- `.github/workflows/hybrid-payload-validation.yml`: CI build and verification.

## Build verification

The latest successful CI build reports:
- Original Hub code segment: 4,810 bytes.
- Original Hub relocation records: 182.
- Combined app relocation records: 294.
- All 182 original Hub relocations found in the combined app.
- Hub's final monitor jump is patched to the hybrid hook trampoline.
- CEmu smoke test on OS 5.3.1: 4/4 screen-state checks passed for installer completion, Hub monitor, Cesium after Alpha+GRAPH, and home after CLEAR.
- Combined Flash App name: `Hub`.

## Runtime blockers

1. Repeat the Alpha flag and full handoff test on OS 5.8.4. The ROM archive in
   the repository contains OS 5.3.1, not 5.8.4.
2. Verify the one-shot marker at `ti.appData+$FE` and `ti.appData+$FF`
   persists across the TI-OS application context transition. These bytes are
   provisional because the include file documents `ti.appData` as used by
   OFFSCRPT/ON SCRPT. Do not treat the allocation as release-safe yet.
3. Test the complete APPS → Hub → Alpha+GRAPH → Cesium → CLEAR → home flow in
   CEmu and on physical hardware.
4. Confirm Up/Down and ordinary Hub keys remain unaffected.

## Safety

- Do not install the experimental module by itself.
- Do not overwrite a foreign GetCSC hook; the trampoline skips installation
  when the hook slot is already active.
- Do not use this as a stable release until runtime tests pass.
- Do not change Cesium's existing CLEAR cleanup/exit path.
