.include "lib/syscall.s"
.include "lib/string.s"

file: .string "_"
    
main:
    MOV %R0 SYS_OPEN
    MOV %R1 file
    MOV %R2 1
    SYSCALL

    @when == CMP.i8 %R0 -1 {
        MOV %R2 10
    }else{
        MOV %R2 100
    }
    HALT
    

    
