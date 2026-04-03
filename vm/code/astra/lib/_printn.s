; printn
; %r0: num
; %r1: temp
; %r2: temp

printn:
    MOV %R2 %ZR
__printn_loop:
    MOV %R1 %R0
    REM %R1 10
    INC %R2
    LEA.8 [%SP - %R2] [%R1 + 48]
    DIV %R0 10
    JEZ __printn_print_loop
    JMP __printn_loop

__printn_print_loop:
    TEST %R2 %R2
    JEZ __printn_end

    STORE.8 [0x80000000] [%SP - %R2]
    DEC %R2
    JMP __printn_print_loop

__printn_end:
    RET
