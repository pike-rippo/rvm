; strcmp -> %R0: %R0 - %R1
; %R0: char*
; %R1: char*
strcmp:
    PUSH %R1
    PUSH %R2
    PUSH %R3
    PUSH %R4
__strcmp_loop:
    LOAD.8 %R2 [%R0]
    LOAD.8 %R3 [%R1]

    PUSH %R0
    MOV %R0 %R2
    SUB %R0 %R3
    JNZ __strcmp_ret

    TEST %R2 %R2
    JEZ __strcmp_ret

    POP %R0
    INC %R0
    INC %R1
    JMP __strcmp_loop
__strcmp_ret:
    POP %ZR
    POP %R4
    POP %R3
    POP %R2
    POP %R1
    RET

; strlen -> %R0: length
; %R0: char*
strlen:
    PUSH %R1
    PUSH %R2
    MOV %R1 0
__strlen_loop:
    LOAD.8 %R2 [%R0]
    TEST %R2 %R2
    JEZ __strlen_end
    INC %R0
    INC %R1
    JMP __strlen_loop
__strlen_end:
    MOV %R0 %R1
    POP %R2
    POP %R1
    RET
