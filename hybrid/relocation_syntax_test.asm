; Test that @ez80.word registers relocations from a virtual code address.
; This is an assembler-only test, not a calculator program.

include 'macros.inc'

app_start 'TEST', 'Relocation table syntax test'

test_code:
	db	$21,$FF,$FF,$FF
	ret

test_code2:
	db	$21,$FF,$FF,$FF
	ret

test_target:
	ret

test_target2:
	ret

virtual at test_code + 1
	@ez80.word test_target
end virtual
virtual at test_code2 + 1
	@ez80.word test_target2
end virtual

app_data
