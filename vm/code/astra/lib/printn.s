; printn
; %r0: num
; %r1: temp

printn:
    PUSH %FP
    MOV %FP %SP

__printn_loop:
    MOV %R1 %R0
    REM %R1 10
    ADD %R1 '0'
    PUSH.8 %R1
    DIV %R0 10
    JEZ __printn_print_loop
    JMP __printn_loop

__printn_print_loop:
    CMP %SP %FP
    JEZ __printn_end

    POP.8 [0x80000000]
    JMP __printn_print_loop

__printn_end:
    MOV %SP %FP
    POP %FP
    RET
