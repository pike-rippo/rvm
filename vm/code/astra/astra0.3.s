.include "lib/syscall.s"    
.include "lib/string.s"    

@define {
    HEAP_SIZE  32568
    TOKEN_SIZE 64
}

@define {
    token_start %R10
    token_size %R11
    char %R12
    src_file_start %R13
    src_file_size %R14
    out_file_start %R15
    read_cursor %R16
    write_cursor %R17
    str %R18
    while_id %R19
}
    
@define {
    t1 %R30
    t2 %R31
}

output: .string "out.s"
tab: .string "    "
while: .string "while"
eq: .string "=="
not_eq: .string "!="
greater: .string ">"
greater_eq: .string ">="
less: .string "<"
less_eq: .string "<="
cmp: .string "CMP "
jmp: .string "JMP "
jez: .string "JEZ "
jnz: .string "JNZ "
jgz: .string "JGZ "
jgez: .string "JGEZ "
jlz: .string "JLZ "
jlez: .string "JLEZ "
start_label_prefix: .string "__WHILE_START_"
end_label_prefix: .string "__WHILE_END_"
error_message: .string "Error: Syntax Error."

;;: itoa:
;;; %R0: value
;;; %R1: ptr
itoa_hex:
    MOV t2 28
itoa_hex_loop:
    MOV t1 %R0
    SHR t1 t2
    AND t1 15

    @if >= t1 10 {
        JMP itoa_hex_alpha
    }
    ADD t1 '0'
    JMP itoa_hex_store
itoa_hex_alpha:
    ADD t1 55                   ; 'A' - 10
itoa_hex_store:
    STORE.8 [%R1] t1
    INC %R1
    SUB t2 4
    @if >= t2 0 {
        JMP itoa_hex_loop
    }
    RET

;;: skip:
skip_loop:  
    INC read_cursor
skip:
    LOAD.8 char [read_cursor]

    @if == char 32 {
        JMP skip_loop
    }
    @if == char '\n' {
        JMP skip_loop
    }
    @if == char '\r' {
        JMP skip_loop
    }
    @if == char '\t' {
        JMP skip_loop
    }
    RET

;;: bump:
bump:
    CALL skip
    MOV t1 0
bump_loop: 
    LOAD.8 char [read_cursor]
    INC read_cursor

    @if == char 32 {
        JMP bump_end
    }
    @if == char '\n' {
        JMP bump_end
    }
    @if == char '\r' {
        JMP bump_end
    }
    @if == char '\t' {
        JMP bump_end
    }
  
    STORE.8 [token_start + t1] char
    @if == char 0 {
        JMP bump_end
    }
    INC t1
    JMP bump_loop
bump_end:
    STORE.8 [token_start + t1] 0
    MOV token_size t1
    RET

;;: write:
;;; %R0: char*
write:
    LOAD.8 t1 [%R0]
    INC %R0
    @if == t1 0 {
        JMP write_end
    }
    STORE.8 [write_cursor] t1
    INC write_cursor
    JMP write
write_end:
    RET
    
;;: expand:
;;; SP
;;; 0 ~ 7: Label str
;;; 8:     0
;;; 9 ~ 17: inst ptr
;;; 18: depth
;;; FP
expand:
    SUB %SP 18
    STORE.8 [%SP + 8] 0
    STORE.8 [%SP + 17] 1
    MOV %R0 while_id
    INC while_id
    MOV %R1 %SP
    CALL itoa_hex

    CALL bump

    MOV %R0 eq
    MOV %R1 token_start
    CALL strcmp
    JEZ switch1_case1

    MOV %R0 not_eq
    MOV %R1 token_start
    CALL strcmp
    JEZ switch1_case2
    
    MOV %R0 greater
    MOV %R1 token_start
    CALL strcmp
    JEZ switch1_case3
    
    MOV %R0 greater_eq
    MOV %R1 token_start
    CALL strcmp
    JEZ switch1_case4
    
    MOV %R0 less
    MOV %R1 token_start
    CALL strcmp
    JEZ switch1_case5
    
    MOV %R0 less_eq
    MOV %R1 token_start
    CALL strcmp
    JEZ switch1_case6
    JMP exit1
switch1_case1:
    STORE [%SP + 9] jnz
    JMP switch1_end
switch1_case2:
    STORE [%SP + 9] jez
    JMP switch1_end
switch1_case3:
    STORE [%SP + 9] jlez
    JMP switch1_end
switch1_case4:
    STORE [%SP + 9] jlz
    JMP switch1_end
switch1_case5:
    STORE [%SP + 9] jgez
    JMP switch1_end
switch1_case6:
    STORE [%SP + 9] jgz
switch1_end:
    MOV %R0 start_label_prefix
    CALL write
    MOV %R0 %SP
    CALL write
    STORE.8 [write_cursor] ':'
    INC write_cursor
    STORE.8 [write_cursor] '\n'
    INC write_cursor
    MOV %R0 tab
    CALL write

    MOV %R0 cmp
    CALL write

    CALL bump
    MOV %R0 token_start
    CALL write
    STORE.8 [write_cursor] ' '
    INC write_cursor

    CALL bump
    MOV %R0 token_start
    CALL write

    CALL bump
    LOAD.8 char [token_start]
    @if != char '{' {
        JMP exit1
    }

    STORE.8 [write_cursor] '\n'
    INC write_cursor
    MOV %R0 tab
    CALL write

    LOAD %R0 [%SP + 9]
    CALL write
    MOV %R0 end_label_prefix
    CALL write
    MOV %R0 %SP
    CALL write
    
copy_body_loop:
    LOAD.8 char [read_cursor]
    INC read_cursor
    @if == char '}' {
        LOAD.8 t1 [%SP + 17]
        DEC t1
        STORE.8 [%SP + 17] t1
        TEST t1 t1
        JEZ copy_body_loop_end
    }
    @if == char '{' {
        LOAD.8 t1 [%SP + 17]
        INC t1
        STORE.8 [%SP + 17] t1
    }
    @if == char 64 {
        CALL handle_anchor
        JMP copy_body_loop
    }
    STORE.8 [write_cursor] char
    INC write_cursor
    JMP copy_body_loop
copy_body_loop_end:
    MOV %R0 jmp
    CALL write
    MOV %R0 start_label_prefix
    CALL write
    MOV %R0 %SP
    CALL write
    STORE.8 [write_cursor] '\n'
    INC write_cursor
    MOV %R0 tab
    CALL write
    
    MOV %R0 end_label_prefix
    CALL write
    MOV %R0 %SP
    CALL write
    STORE.8 [write_cursor] ':'
    INC write_cursor
    STORE.8 [write_cursor] '\n'
    INC write_cursor
    ADD %SP 18
    RET

   
;;: main:
main:
    ; allocate
    
    MOV %R0 SYS_SBRK
    MOV %R1 TOKEN_SIZE
    SYSCALL
    MOV token_start %R0
    
    MOV %R0 SYS_MMAP
    MOV %R1 HEAP_SIZE
    SYSCALL
    MOV src_file_start %R0
    MOV read_cursor src_file_start

    MOV %R0 SYS_MMAP
    SYSCALL
    MOV out_file_start %R0
    MOV write_cursor out_file_start

    ; input
    MOV %R0 SYS_READ
    MOV %R1 STDIN
    MOV %R2 src_file_start
    MOV %R3 HEAP_SIZE
    SYSCALL
    MOV src_file_size %R0

loop1:
    LOAD.8 char [read_cursor]
    INC read_cursor
    @if == char 64 {
        CALL handle_anchor
        JMP loop1
    }
    STORE.8 [write_cursor] char
    INC write_cursor
    @if == char 0 {
        JMP loop1_end
    }
    JMP loop1

handle_anchor:
    CALL bump
    MOV %R0 while
    MOV %R1 token_start
    CALL strcmp
    @if == %R0 0 {
        CALL expand
        RET
    }
    STORE.8 [write_cursor] 64
    INC write_cursor
    MOV %R0 token_start
    CALL write
    STORE.8 [write_cursor] ' '
    INC write_cursor
    RET
    
loop1_end:
    MOV %R0 SYS_OPEN
    MOV %R1 output
    MOV %R2 5
    MOV %R3 O_WRITE_ONLY
    OR %R3 O_CREATE
    OR %R3 O_TRUNCATE
    SYSCALL

    MOV %R1 %R0
    MOV %R0 SYS_WRITE
    MOV %R2 out_file_start
    LEA %R3 [write_cursor - out_file_start - 1]
    SYSCALL

    MOV %R0 SYS_CLOSE
    SYSCALL
    
exit0:
    MOV %R0 0
    HALT

exit1:
    MOV %R0 SYS_WRITE
    MOV %R1 STDERR
    MOV %R2 error_message
    MOV %R3 .len(error_message)
    SYSCALL
    MOV %R1 1
    HALT


