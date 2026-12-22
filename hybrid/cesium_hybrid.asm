; Combined original TI Hub + Cesium Flash App.
; Build from the repository root after running hybrid/extract_hub.py.
; The generated installer is a transfer .8xp; it installs the Flash App named Hub.

cesium_name := 'Hub'
cesium_version := '3.8.0-hybrid'
cesium_copyright := '(C)  2015-2026  MATTHEW  WALTZ'

include 'macros.inc'

; Reuse the existing installer to create the combined Flash App.
include 'installer.asm'

app_start cesium_name, cesium_copyright

; This is the Flash App's actual entry point. It selects the original Hub
; startup for normal APPS launches, or Cesium after a one-shot shortcut launch.
include 'hybrid/hub_cesium_handoff.asm'

; Original Hub code segment extracted from Hub_CE_5.4.0.0034.8ek.
; The extractor replaces the monitor JP operand with FFFFFF for relocation.
hub_payload:
	file 'build/hybrid/hub_payload.bin'
	include 'build/hybrid/hub_relocations.inc'

; Redirect Hub's final JP ti.Mon to the trampoline above.
app.relocations equ hub_payload + $001045 - app.base, hybrid_hub_monitor_entry - app.base

; Hub's original executable entry was a JP to code-relative $0EEF.
hub_original_entry := hub_payload + $000EEF

; Cesium's existing entry and relocatable runtime.
cesium_start:
	cesium_code.run

relocate cesium_code, ti.pixelShadow
	include 'main.asm'
	include 'exit.asm'
	include 'edit.asm'
	include 'search.asm'
	include 'view-vat-items.asm'
	include 'view-apps.asm'
	include 'view-usb.asm'
	include 'features.asm'
	include 'settings.asm'
	include 'gui.asm'
	include 'lcd.asm'
	include 'libload.asm'
	include 'usb.asm'
	include 'find.asm'
	include 'sort.asm'
	include 'luts.asm'
	include 'ports.asm'
	include 'sprites.asm'
	include 'util.asm'
	include 'strings.asm'
end relocate

; Keep the remaining Cesium routines and data in Flash.
include 'execute.asm'
include 'flash.asm'
include 'hooks.asm'
include 'data.asm'
