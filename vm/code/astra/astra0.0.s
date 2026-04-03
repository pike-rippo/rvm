.include "lib/syscall.s"    
.include "lib/string.s"    

.define HEAP_SIZE  32568
.define TOKEN_SIZE 64

.define token_start %R10
.define token_size %R11
.define char %R12
.define src_file_start %R13
.define src_file_size %R14
.define out_file_start %R15
.define read_cursor %R16
.define write_cursor %R17
.define str %R18

.define t1 %R30
.define t2 %R31

output: .string "out.s"
define: .string "define"
global_define: .string "global_define"
dot_define: .string ".define "
dot_global_define: .string ".global_define " 
error_message: .string "Error: Unknown anchor detected."

skip_loop:  
    INC read_cursor
skip:
    LOAD.8 char [read_cursor]

    CMP char ' '
    JEZ skip_loop
    CMP char '\n'
    JEZ skip_loop
    CMP char '\r'
    JEZ skip_loop
    CMP char '\t'
    JEZ skip_loop
    RET

lex_token:
    CALL skip
    MOV t1 0
lex_token_loop: 
    LOAD.8 char [read_cursor]
    INC read_cursor
    
    CMP char ' '
    JEZ lex_token_end
    CMP char '\n'
    JEZ lex_token_end
    CMP char '\r'
    JEZ lex_token_end
    CMP char '\t'
    JEZ lex_token_end
    
    STORE.8 [token_start + t1] char
    TEST char char
    JEZ lex_token_end
    INC t1
    JMP lex_token_loop
lex_token_end:
    STORE.8 [token_start + t1] 0
    MOV token_size t1
    RET

write:
    LOAD.8 t1 [%R0]
    INC %R0
    TEST t1 t1
    JEZ write_end
    STORE.8 [write_cursor] t1
    INC write_cursor
    JMP write
write_end:
    RET
    
expand:
    CALL lex_token
    CMP.8 [token_start] '{'
    JNZ exit1
expand_loop:
    CALL lex_token
    CMP.8 [token_start] '}'
    JEZ expand_end
    MOV %R0 str
    CALL write
    MOV %R0 token_start
    CALL write
    STORE.8 [write_cursor] ' '
    INC write_cursor
    
    CALL lex_token
    MOV %R0 token_start
    CALL write
    STORE.8 [write_cursor] '\n'
    INC write_cursor
    JMP expand_loop
expand_end: 
    RET
    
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
    CMP char 64
    JEZ branch1
    STORE.8 [write_cursor] char
    INC write_cursor
    TEST char char
    JEZ loop1_end
    JMP loop1

branch1:
    CALL lex_token
    MOV %R0 define
    MOV %R1 token_start
    CALL strcmp
    JEZ branch2

    MOV %R0 global_define
    MOV %R1 token_start
    CALL strcmp
    JEZ branch3

    JMP exit1
    
branch2:
    MOV str dot_define
    CALL expand
    JMP loop1

branch3:
    MOV str dot_global_define
    CALL expand
    JMP loop1

branch4:
    STORE.8 [write_cursor] 64
    INC write_cursor
    MOV %R0 token_start
    CALL write
    JMP loop1
    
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
    MOV %R3 31
    SYSCALL
    MOV %R1 1
    HALT

