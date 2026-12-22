; Test whether manually appended app.relocations pairs are accepted by FASMG.
; This is an assembler-only test, not a calculator program.

include 'macros.inc'

app_start 'TEST', 'Relocation table syntax test'

test_code:
	db	$21,$FF,$FF,$FF
	app.relocations equ test_code + 1 - app.base, test_target - app.base
	ret

test_code2:
	db	$21,$FF,$FF,$FF
	app.relocations equ test_code2 + 1 - app.base, test_target2 - app.base
	ret

test_target:
	ret

test_target2:
	ret

app_data
