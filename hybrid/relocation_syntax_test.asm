; Test that relocation pairs appended through a macro accumulate in app.relocations.
; This is an assembler-only test, not a calculator program.

include 'macros.inc'

app_start 'TEST', 'Relocation table syntax test'

macro add_test_reloc? hole, target
	app.relocations equ hole, target
end macro

test_code:
	db	$21,$FF,$FF,$FF
	add_test_reloc test_code + 1 - app.base, test_target - app.base
	ret

test_code2:
	db	$21,$FF,$FF,$FF
	add_test_reloc test_code2 + 1 - app.base, test_target2 - app.base
	ret

test_target:
	ret

test_target2:
	ret

purge add_test_reloc
app_data
