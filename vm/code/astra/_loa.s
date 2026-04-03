.include "lib/string.s"
.include "lib/syscall.s"

@define {
    NIL 0
    CELL_SIZE 16
    CAR_OFFSET 0
    CDR_OFFSET 8

    BUFFER_SIZE 4096
    INPUT_SIZE 32568
    VAR_HEAP_SIZE 32568
    VAR_ENV_SIZE 32568
    
    HEAP_START %R10

    input_ptr %R11

    var_heap_ptr %R26
    var_env_head %R27
    buffer %R28
    buffer_cursor %R29
    t1 %R30
    t2 %R31
}

@string {
    nil "NIL"
    dot " . "
}    

@string {
    err_expect_filename "usage: loa <filename>"
}
    
;;: init_loa:
init_loa:
    MOV %R0 SYS_MMAP
    MOV %R1 INPUT_SIZE
    SYSCALL
    MOV input_ptr %R0 
    
    LOAD %R0 [%FP - 16]
    CALL strlen
    MOV %R2 %R0

    MOV %R0 SYS_OPEN
    LOAD %R1 [%FP - 16]
    MOV %R3 O_READ_ONLY
    SYSCALL
    MOV %R1 %R0

    MOV %R0 SYS_READ
    MOV %R2 input_ptr
    MOV %R3 INPUT_SIZE
    SYSCALL

    MOV %R0 SYS_MMAP
    MOV %R1 128
    SYSCALL
    MOV buffer %R0
    MOV buffer_cursor buffer


    MOV %R0 SYS_MMAP
    MOV %R1 VAR_HEAP_SIZE
    SYSCALL
    MOV var_heap_ptr %R0
    MOV HEAP_START %R0
    
    MOV %R0 SYS_MMAP
    MOV %R1 VAR_ENV_SIZE
    SYSCALL
    MOV var_env_head %R0
    
    RET

;;: write_str:
write_str:
    @loop {
        LOAD.8 t1 [%R0]
        INC %R0
        @if == t1 0 {
            @break
        }
        STORE.8 [buffer_cursor] t1
        INC buffer_cursor
    }
    RET
    
;;: write_int:
write_int:
    MOV t1 %SP
    @loop {
        MOV t2 %R0
        REM t2 10
        ADD t2 '0'
        PUSH.8 t2
        DIV %R0 10
        @if == %R0 0 {
            @break
        }
    }
    @while != t1 %SP {
        POP.8 [buffer_cursor]
        INC buffer_cursor
    }
    RET
    
;;: cons:
cons:
    STORE [var_heap_ptr] %R0
    STORE [var_heap_ptr + CDR_OFFSET] %R1
    MOV %R0 var_heap_ptr
    ADD var_heap_ptr CELL_SIZE
    RET


;;: print:
print:
    MOV buffer_cursor buffer
    PUSH %R0
    CALL print_expr
    STORE.8 [buffer_cursor] '\n'
    INC buffer_cursor

    MOV %R0 SYS_WRITE
    MOV %R1 STDOUT
    MOV %R2 buffer
    LEA %R3 [buffer_cursor - buffer]
    SYSCALL
    POP %R0
    RET
    
;;: print_expr:
print_expr: 
    @if == %R0 NIL {
        MOV %R0 nil
        CALL write_str
        RET
    }
    @if < %R0 HEAP_START {
        CALL write_int
    }else{
        PUSH %R0
        STORE.8 [buffer_cursor] '('
        INC buffer_cursor
        LOAD %R1 [%SP]
        LOAD %R0 [%R1 + CAR_OFFSET]
        CALL print_expr

        MOV %R0 dot
        CALL write_str

        LOAD %R1 [%SP]
        LOAD %R0 [%R1 + CDR_OFFSET]
        CALL print_expr

        STORE.8 [buffer_cursor] ')'
        INC buffer_cursor
        POP %R0
    }
    RET

;;: skip:
skip:
    @loop {
        LOAD.8 %R0 [input_ptr]
        @if == %R0 0 {
            @break
        }
        @if > %R0 32 {
            @break
        }
        INC input_ptr
    }
    RET
 
;;: read_number:
read_number:
    PUSH %R1
    MOV %R1 0
    @loop {
        LOAD.8 %R0 [input_ptr]
        @if < %R0 '0' {
            @break
        }
        @if > %R0 '9' {
            @break
        }
        MUL %R1 10
        SUB %R0 '0'
        ADD %R1 %R0
        INC input_ptr
    }
    MOV %R0 %R1
    POP %R1
    RET
    
;;: read_expr:
read_expr:
    CALL skip
    LOAD.8 %R0 [input_ptr]

    @if == %R0 '(' {
        INC input_ptr
        CALL read_list
        RET
    }

    @loop {
        @if >= %R0 '0' {
            @if <= %R0 '9' {
                CALL read_number
                @break
            }
        }
        MOV %R0 NIL
        @break
    }
    RET

;;: read_list:
read_list:
    CALL skip
    LOAD.8 %R0 [input_ptr]

    @if == %R0 ')' {
        INC input_ptr
        MOV %R0 NIL
        RET
    }

    CALL read_expr
    PUSH %R0

    CALL read_list
    MOV %R1 %R0

    POP %R0
    CALL cons
    RET

;;: lookup:
;;; %R0: Symbol
;;; %R1: env
lookup:
    @while != %R1 NIL {
        PUSH %R1
        LOAD %R2 [%R1 + CAR_OFFSET]
        LOAD %R3 [%R2 + CAR_OFFSET]
        @if == %R0 %R3 {
            LOAD %R0 [%R2 + CDR_OFFSET]
            POP %R1
            RET
        }
        POP %R1
        LOAD %R1 [%R1 + CDR_OFFSET]
    }
    MOV %R0 NIL
    RET

;;: eval:
eval:   
    @if < %R0 var_heap_ptr {
        RET
    }

    PUSH %R1
    PUSH %R0
    LOAD %R2 [%R0 + CAR_OFFSET]


    
;;: main:
main:
    LOAD %R0 [%FP - 8]
    @if != %R0 2 {
        MOV %R0 SYS_WRITE
        MOV %R1 STDERR
        MOV %R2 err_expect_filename
        MOV %R3 .len(err_expect_filename)
        SYSCALL
        MOV %R0 1
        HALT
    }
    
    CALL init_loa
    
    CALL read_expr
    CALL print
    
    HALT
