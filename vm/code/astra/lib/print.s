; print
; %R0: char*
; %R1: tmp

.define ptr %R0
.define tmp %R1

print:
    LOAD.8 tmp [ptr]
    TEST tmp tmp
    JEZ __print_end
    STORE.8 [0x80000000] tmp
    INC ptr
    JMP print
__print_end:
    RET
