; Assembly-only syntax/link test for the experimental handoff module.
; This output is NOT an installable hybrid and must never be sent to a calc.

include 'macros.inc'

app_start 'TEST', 'HUB handoff assembly syntax test'

hub_original_entry:
	ret

cesium_start:
	ret

include 'hybrid/hub_cesium_handoff.asm'

app_data
