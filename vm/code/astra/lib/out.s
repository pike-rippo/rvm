.include "syscall.s"

;;: print:
;;; %R0: char*
print:  
    PUSH %R1
    MOV %R1 STDOUT
    CALL __print_entry
    POP %R1
    RET

;;: eprint:
;;; %R0: char*
eprint:  
    PUSH %R1
    MOV %R1 STDERR
    CALL __print_inner
    POP %R1
    RET

__print_entry:
    PUSH %R2
    PUSH %R3
    CALL __print_inner
    POP %R3
    POP %R2
    RET

__print_inner:
    PUSH %R0
    MOV %R3 0
    __LOOP_START_00000000:
        LOAD.8 %R2 [%R0]
        TEST.8 %R2 %R2 
        JNZ __IF_ELSE_00000000
            JMP __LOOP_END_00000000
        __IF_ELSE_00000000:
        INC %R0
        INC %R3
    JMP __LOOP_START_00000000
    __LOOP_END_00000000:
    MOV %R0 SYS_WRITE
    POP %R2
    SYSCALL
    MOV %R0 %R2
    RET

