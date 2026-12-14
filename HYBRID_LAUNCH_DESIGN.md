# Hybrid HUB / Cesium launch dispatcher — preparation

Status: design only. This file does not add executable dispatcher code and does not claim that a merged app builds or runs.

## Intended behavior

- Opening **HUB** from the calculator's Apps menu starts the original TI Hub application normally.
- Pressing **ON + ENTER** starts the Cesium interface embedded in the same installed Flash App.
- The two arrow keys are not used as a launch shortcut in this hybrid design; they retain their normal calculator behavior.
- Existing unrelated ON shortcuts should remain unchanged unless testing shows a conflict.

## Proposed control flow

1. The GetKey hook recognizes ON + ENTER.
2. Immediately before asking TI-OS to launch the app named `HUB`, the hook writes a one-shot launch reason (`CESIUM`) to a dedicated, OS-safe handoff location.
3. The unified Flash App's startup dispatcher reads and validates that handoff marker, then clears it immediately.
4. If the marker is valid, startup enters Cesium's existing `cesium_start` path.
5. If no marker is present, startup enters the original TI Hub app's genuine entry point.

Conceptual pseudocode (not assembler and not yet safe to compile):

```text
ON+ENTER hook:
    set one_shot_launch_reason = CESIUM
    ask TI-OS to launch HUB

HUB unified app entry:
    reason = read_and_clear(one_shot_launch_reason)
    if reason == CESIUM:
        start Cesium
    else:
        start original TI Hub app
```

## Integration points found in the current source

- `hooks.asm / hook_get_key`: currently detects Up + Down and sends it to `hook_execute_cesium`. That behavior must be replaced for the hybrid design.
- `hooks.asm / hook_execute_cesium`: currently launches the app by copying `data_string_cesium_name` into the TI-OS program buffer and forcing the app command. With `cesium_name := 'HUB'`, this is the existing app-launch path that can be reused for ON + ENTER.
- `cesium.asm / cesium_start`: currently enters Cesium directly after `app_start`. The dispatcher will need to sit at the actual Flash App entry boundary, before the current direct Cesium startup.
- `data.asm / data_string_cesium_name`: derives the launch name from `cesium_name`, currently `HUB`.

## Required before implementing executable code

1. Obtain the genuine TI Hub CE `.8ek` binary (or a trustworthy dump of the installed app).
2. Parse its Flash App container and inspect the app header, entry point, relocation assumptions, interrupt/hook behavior, RAM usage, and any OS services it expects.
3. Determine whether the Hub payload can be preserved at its required addresses or whether a safe relocation strategy exists.
4. Identify a handoff byte/word that is safe across the TI-OS app-launch transition and cannot be mistaken for stale state. Do not pick an arbitrary fixed RAM address.
5. Confirm the app entry semantics used by this exact calculator OS and verify the dispatcher's stack/register/interrupt state requirements.
6. Build and test on an emulator, then on real hardware. Verify normal Hub commands, normal Apps-menu launch, ON + ENTER launch, individual arrow keys, and all retained ON shortcuts.

## Important constraints

- Do not invent the original Hub entry address or jump into an assumed offset.
- Do not overwrite unused-looking bytes in the Hub binary until the complete image and references have been analyzed.
- Do not treat a modified TI-signed app as installable through the ordinary signed-app transfer path. The final installation method must be validated separately.
- Keep the original Hub behavior as the default path; Cesium is the alternate path only when the one-shot marker is valid.

This design intentionally stops short of a binary patch or an unverified assembly stub. The missing Hub binary determines the real entry point, memory constraints, and whether this architecture is feasible.
