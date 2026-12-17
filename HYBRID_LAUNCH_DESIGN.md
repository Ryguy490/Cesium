# HUB / Cesium in-app Alpha+F5 handoff — preparation

Status: investigation and integration preparation only. No executable hybrid dispatcher is claimed, and no build or calculator test has been completed.

## Required behavior

1. Open **HUB** from the calculator's Apps menu (press APPS, then HUB's assigned number). This starts the original TI Hub interface.
2. While inside the original Hub interface, press **Alpha + F5 (GRAPH)** to hand off directly to the Cesium interface within the same installed Flash App.
3. There is **no ON + ENTER shortcut**.
4. Up + Down are never a Cesium shortcut and retain their normal behavior.
5. Normal Hub operation remains available until Alpha + F5 is pressed.

Alpha + F5 is intentionally reserved while the original Hub interface is active. TI documents Alpha + F5 as a context-sensitive shortcut menu, so that native menu may be unavailable while Hub is running. The key must not be intercepted outside Hub.

## Required architecture

The Alpha + F5 detector must run while the original Hub executable is active. Cesium's existing GetCSC hook is not sufficient: Cesium installs its own hooks during its startup, but those hooks are not automatically active in the original Hub application.

The hybrid app therefore needs a unified entry and a Hub-side in-app handoff:

```text
HUB Flash App entry
    -> start the original Hub payload

Original Hub key handling
    -> recognize Alpha modifier + F5
    -> perform a validated transition to Cesium

Cesium startup
    -> initialize Cesium's expected OS/application state
```

This is not an Apps-menu relaunch. The transition must not return to TI-OS to launch HUB again.

## Findings from the supplied Hub binary

The repository now contains `Hub_CE_5.4.0.0034.8ek`.

Static inspection established:

- It is a TI Flash App container with a `**TIFL**` header.
- The embedded executable header begins at file offset `0x14e`.
- Its entry offset is `0x46e` relative to the embedded executable header.
- The code segment is 4,810 bytes.
- Its relocation table contains 182 structurally valid code-relative entries, each pointing to a three-byte relocation placeholder.
- The startup routine and Hub command strings were identified.

These findings are useful for planning a dispatcher, but they do not prove that the original Hub payload can be safely relocated or that a direct Cesium handoff is safe.

## Keyboard detection research

The TI-84 Plus CE GetCSC interface returns raw scan codes; it does not translate Alpha modifiers into a different F5 scan code. The modifier must be checked separately.

A reverse-engineering reference for the TI-84 Plus OS documents Alpha state in the keyboard modifier flags, but that is not enough to assume the exact flag address/bit and calling convention for the user's CE OS 5.8.4. Before adding executable detection, verify the CE-specific flag and whether Hub's own key loop can safely observe it without breaking ordinary input.

## Remaining implementation blockers

1. Identify how the original Hub app obtains and processes keys, and whether its code can be safely instrumented or wrapped.
2. Verify the Alpha modifier state and F5 scan code on TI-84 Plus CE OS 5.8.4.
3. Determine how to preserve the Hub executable's relocation assumptions and required memory addresses in the combined Flash App.
4. Establish the precise runtime state Cesium requires (stack, IY, app flags, hooks, interrupt state, LCD state, and OS context) before entering `cesium_start` / `main_cesium`.
5. Design a return path or explicitly determine whether switching to Cesium is one-way until the user exits Cesium.
6. Build the combined app, validate installation/signing constraints, test in an emulator, and then test on the physical calculator.

## Safety constraints

- Do not invent the Hub entry address or jump into an assumed offset.
- Do not overwrite apparently unused bytes until all references and relocation behavior have been analyzed.
- Do not choose an arbitrary RAM byte as a handoff marker.
- Do not jump directly into Cesium without reproducing the OS/application initialization that Cesium expects.
- Keep the original Hub app as the default Apps-menu entry path.
- Do not add an ON + ENTER shortcut.

The current branch removes the old ON + ENTER dispatch from Cesium's key hook. It does not yet implement the Hub-side Alpha + F5 detector or the combined executable.
