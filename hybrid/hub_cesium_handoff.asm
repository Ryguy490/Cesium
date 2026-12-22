; Experimental HUB -> Cesium in-app handoff.
;
; This module is a source-level prototype. It is not yet wired into the
; prebuilt Hub payload, and it has not been assembled or run on a calculator.
;
; Required integration:
;   1. Make hybrid_entry_dispatch the Flash App entry point.
;   2. Set hub_original_entry to the relocated Hub startup address.
;   3. Patch Hub's final JP ti.Mon to JP hybrid_hub_monitor_entry.
;   4. Place cesium_start and this module in the same Flash App.
;   5. Validate the temporary marker allocation before hardware use.
;
; Hook ABI is the CE GetCSC post-scan convention:
;   A = $1B, B = raw scan code.
; Pass-through returns A=B with NZ. A handled event returns A=0 with Z.
;
; This relies on the Alpha flag still being set when the GetCSC hook runs.
; That timing must be verified on OS 5.8.4 before release.

hybrid_resume_flag := ti.appData + $FE
hybrid_resume_guard := ti.appData + $FF
hybrid_resume_magic := $A7
hybrid_resume_guard_magic := $58

; Entry dispatcher. The build must set the Flash App's execution entry point
; to this label, ahead of the embedded Hub startup routine.
hybrid_entry_dispatch:
	ld	a,(hybrid_resume_flag)
	cp	a,hybrid_resume_magic
	jr	nz,.start_hub
	ld	a,(hybrid_resume_guard)
	cp	a,hybrid_resume_guard_magic
	jr	nz,.start_hub

	; Consume the one-shot marker before entering Cesium.
	xor	a,a
	ld	(hybrid_resume_flag),a
	ld	(hybrid_resume_guard),a
	jp	cesium_start

.start_hub:
	jp	hub_original_entry


; Replace Hub's original final JP ti.Mon with a JP to this routine.
; Do not steal an existing GetCSC hook: leave Hub running normally if another
; resident application owns that slot.
hybrid_hub_monitor_entry:
	push	af,bc,de,hl,ix,iy
	ex	af,af'
	push	af
	ex	af,af'
	exx
	push	bc,de,hl
	exx

	ld	iy,ti.flags
	bit	ti.getCSCHookActive,(iy + ti.hookflags2)
	jr	nz,.restore_and_enter_monitor

	ld	hl,hybrid_getcsc_hook
	call	ti.SetGetCSCHook

.restore_and_enter_monitor:
	exx
	pop	hl,de,bc
	exx
	ex	af,af'
	pop	af
	ex	af,af'
	pop	iy,ix,hl,de,bc,af
	jp	ti.Mon


; Flash-resident GetCSC hook. The hook is intentionally limited to the
; original Hub monitor lifetime: it is installed by Hub's monitor-entry
; trampoline and is cleared by the normal application transition to Cesium.
hybrid_getcsc_hook:
	db	$83
	cp	a,$1B
	ret	nz

	; Preserve all documented/undocumented callback state before inspection.
	push	af,bc,de,hl,ix,iy
	ex	af,af'
	push	af
	ex	af,af'
	exx
	push	bc,de,hl
	exx

	ld	a,b
	cp	a,ti.skGraph
	jr	nz,.pass_through

	ld	iy,ti.flags
	bit	ti.shiftAlpha,(iy + ti.shiftFlags)
	jr	z,.pass_through

	; Prepare a one-shot marker, then relaunch this same Flash App through
	; TI-OS. The entry dispatcher consumes the marker and starts Cesium.
	ld	a,hybrid_resume_magic
	ld	(hybrid_resume_flag),a
	ld	a,hybrid_resume_guard_magic
	ld	(hybrid_resume_guard),a
	call	hybrid_launch_self
	; If the OS launch unexpectedly returns, clear the marker and pass the
	; original key through rather than leaving a stale launch request.
	xor	a,a
	ld	(hybrid_resume_flag),a
	ld	(hybrid_resume_guard),a
	jr	.pass_through

.pass_through:
	exx
	pop	hl,de,bc
	exx
	ex	af,af'
	pop	af
	ex	af,af'
	pop	iy,ix,hl,de,bc,af
	ld	a,b
	or	a,a
	ret


; Use the TI-OS external-application context path, as used by CE Menu Locker
; and CEaShell. This launches the combined app itself; the one-shot marker
; selects Cesium at its entry point.
hybrid_launch_self:
	ld	hl,hybrid_app_name
	call	ti.FindAppStart
	ret	c

	ld	iy,ti.flags
	di
	ld	a,ti.kQuit
	call	ti.PullDownChk
	ld	a,ti.kQuit
	call	ti.NewContext0
	call	ti.CursorOff
	call	ti.RunIndicOff
	xor	a,a
	ld	(ti.menuCurrent),a

	ld	hl,hybrid_app_name
	ld	de,ti.progCurrent + 1
	ld	bc,9
	ldir
	ld	a,ti.AppObj
	ld	(ti.progCurrent),a

	ld	hl,hybrid_app_name
	ld	de,ti.progToEdit
	ld	bc,8
	ldir
	ld	a,ti.kExtApps
	call	ti.NewContext0
	ld	a,ti.kClear
	jp	ti.JForceCmd

hybrid_app_name:
	db	"Hub",0,0,0,0,0,0
