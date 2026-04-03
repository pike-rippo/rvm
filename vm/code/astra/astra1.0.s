.include "lib/syscall.s"
.include "lib/string.s"

;;: define:
@define {
    HEAP_SIZE 32568
    TOKEN_SIZE 128

    token_start %R10
    token_size %R11
    char %R12
    src_file_start %R13
    src_file_size %R14
    out_file_start %R15
    read_cursor %R16
    write_cursor %R17
    directive_str %R18
    if_id %R19
    loop_id %R20
    depth %R21
    current_loop_id_ptr %R22
    
    t1 %R30
    t2 %R31
}


;;: string:
output: .string "out.s"
tab: .string "    "
define: .string "define"
global_define: .string "global_define"
string: .string "string"
if: .string "if"
else: .string "}else{"
while: .string "while"
loop: .string "loop"
break: .string "break"
continue: .string "continue"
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
if_else_label: .string "__IF_ELSE_"
if_end_label: .string "__IF_END_"
dot_define: .string ".define "
dot_global_define: .string ".global_define " 
dot_string: .string ": .string " 
loop_start_label: .string "__LOOP_START_"
loop_end_label: .string "__LOOP_END_"

;;: error:
error_unknown_anchor: .string "error: unknown anchor\n"
error_expect_string: .string "error: expected string\n"
error_unterminated_string_literal: .string "error: unterminated string literal\n"
error_syntax_error: .string "error: syntax error\n"
error_unknown_operator: .string "error: unknown operator\n"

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
    
;;: read_string:
read_string:
    CALL skip
    MOV t1 0
    LOAD.8 char [read_cursor]
    INC read_cursor
    @if != char 34 {
        MOV %R2 error_expect_string
        MOV %R3 .len(error_expect_string)
        JMP exit1
    }
    STORE.8 [token_start] 34
    INC t1
read_string_loop:
    LOAD.8 char [read_cursor]
    INC read_cursor
    STORE.8 [token_start + t1] char
    INC t1
    @if == char 34 {
        JMP read_string_end
    }
    @if == char 0 {
        MOV %R2 error_unterminated_string_literal
        MOV %R3 .len(error_unterminated_string_literal)
        JMP exit1
    }
    JMP read_string_loop
read_string_end:
    STORE.8 [token_start + t1] 0
    MOV token_size t1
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
    @if == char 0 {
        JMP bump_end
    }

    STORE.8 [token_start + t1] char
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

;;: parse_op:
parse_op:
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
    
    MOV %R2 error_unknown_operator
    MOV %R3 .len(error_unknown_operator)
    JMP exit1
switch1_case1:
    STORE [%FP - 17] jnz
    JMP switch1_end
switch1_case2:
    STORE [%FP - 17] jez
    JMP switch1_end
switch1_case3:
    STORE [%FP - 17] jlez
    JMP switch1_end
switch1_case4:
    STORE [%FP - 17] jlz
    JMP switch1_end
switch1_case5:
    STORE [%FP - 17] jgez
    JMP switch1_end
switch1_case6:
    STORE [%FP - 17] jgz
switch1_end:
    RET

;;: handle_anchor:
handle_anchor:
    CALL bump
    
    MOV %R0 define
    MOV %R1 token_start
    CALL strcmp
    @if == %R0 0 {
        MOV directive_str dot_define
        CALL expand_define
        RET
    }

    MOV %r0 global_define
    MOV %R1 token_start
    CALL strcmp
    @if == %R0 0 {
        MOV directive_str dot_global_define
        CALL expand_define
        RET
    }

    MOV %R0 string
    MOV %R1 token_start
    CALL strcmp
    @if == %R0 0 {
        CALL expand_string
        RET
    }
    
    MOV %R0 if
    MOV %R1 token_start
    CALL strcmp
    @if == %R0 0 {
        CALL expand_if
        RET
    }

    MOV %R0 while
    MOV %R1 token_start
    CALL strcmp
    @if == %R0 0 {
        CALL expand_while
        RET
    }

    MOV %R0 loop
    MOV %R1 token_start
    CALL strcmp
    @if == %R0 0 {
        CALL expand_loop
        RET
    }

    MOV %R0 break
    MOV %R1 token_start
    CALL strcmp
    @if == %R0 0 {
        CALL expand_break
        RET
    }

    MOV %R0 continue
    MOV %R1 token_start
    CALL strcmp
    @if == %R0 0 {
        CALL expand_continue
        RET
    }

    MOV %R2 error_unknown_anchor
    MOV %R3 .len(error_unknown_anchor)
    JMP exit1

;;: expand_define:
expand_define:  
    CALL bump
    CMP.8 [token_start] '{'
    MOV %R2 error_syntax_error
    MOV %R3 .len(error_syntax_error)
    JNZ exit1
expand_define_loop:
    CALL bump
    CMP.8 [token_start] '}'
    JEZ expand_define_end
    MOV %R0 directive_str
    CALL write
    
    MOV %R0 token_start
    CALL write
    STORE.8 [write_cursor] ' '
    INC write_cursor

    CALL bump
    MOV %R0 token_start
    CALL write
    STORE.8 [write_cursor] '\n'
    INC write_cursor
    JMP expand_define_loop
expand_define_end:
    RET
    
;;: expand_string:
expand_string:  
    CALL bump
    CMP.8 [token_start] '{'
    MOV %R2 error_syntax_error
    MOV %R3 .len(error_syntax_error)
    JNZ exit1
expand_string_loop:
    CALL bump
    CMP.8 [token_start] '}'
    JEZ expand_string_end
    MOV %R0 token_start
    CALL write

    MOV %R0 dot_string
    CALL write

    CALL read_string
    MOV %R0 token_start
    CALL write
    STORE.8 [write_cursor] '\n'
    INC write_cursor
    JMP expand_string_loop
expand_string_end:
    RET

;;: expand_if:
;;; SP
;;; 17 - 10: inst str ptr
;;; 9 - 2: label id str
;;; 1: '\0'
;;; FP
expand_if:
    INC depth
    PUSH %FP
    MOV %FP %SP
    SUB %SP 17
    STORE.8 [%FP - 1] 0
    MOV %R0 if_id
    INC if_id
    LEA %R1 [%FP - 9]
    CALL itoa_hex

    CALL parse_op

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
        MOV %R2 error_syntax_error
        MOV %R3 .len(error_syntax_error)
        JMP exit1
    }

    STORE.8 [write_cursor] '\n'
    INC write_cursor

    MOV %R0 tab
    CALL write

    LOAD %R0 [%FP - 17]
    CALL write

    MOV %R0 if_else_label
    CALL write
    LEA %R0 [%FP - 9]
    CALL write
    STORE.8 [write_cursor] '\n'
    INC write_cursor
expand_if_loop:
    LOAD.8 char [read_cursor]
    @if == char '}' {
        CALL bump
        CMP token_size 1
        JEZ expand_if_loop_end
    
        MOV %R0 token_start
        MOV %R1 else
        CALL strcmp
        MOV %R2 error_syntax_error
        MOV %R3 .len(error_syntax_error)
        JNZ exit1
        MOV %R0 jmp
        CALL write
        MOV %R0 if_end_label
        CALL write
        LEA %R0 [%FP - 9]
        CALL write
        STORE.8 [write_cursor] '\n'
        INC write_cursor
        MOV %R0 if_else_label
        CALL write
        LEA %R0 [%FP - 9]
        CALL write
        STORE.8 [write_cursor] ':'
        INC write_cursor
        JMP expand_else_loop
    }
    INC read_cursor
    @if == char 64 {
        CALL handle_anchor
        JMP expand_if_loop
    }
    STORE.8 [write_cursor] char
    INC write_cursor
    JMP expand_if_loop

expand_if_loop_end:
    MOV %R0 if_else_label
    CALL write
    LEA %R0 [%FP - 9]
    CALL write
    STORE.8 [write_cursor] ':'
    INC write_cursor
    STORE.8 [write_cursor] '\n'
    INC write_cursor
    MOV %SP %FP
    POP %FP
    DEC depth
    RET

expand_else_loop:
    LOAD.8 char [read_cursor]
    INC read_cursor
    @if == char '}' {
        JMP expand_else_loop_end
    }
    @if == char 64 {
        CALL handle_anchor
        JMP expand_else_loop
    }
    STORE.8 [write_cursor] char
    INC write_cursor
    JMP expand_else_loop
    
expand_else_loop_end:
    MOV %R0 if_end_label
    CALL write
    LEA %R0 [%FP - 9]
    CALL write
    STORE.8 [write_cursor] ':'
    INC write_cursor
    STORE.8 [write_cursor] '\n'
    INC write_cursor
    MOV %SP %FP
    POP %FP
    DEC depth
    RET

    
    
;;: expand_while:
;;; SP
;;; 17 - 10: inst str ptr
;;; 9 - 2: label id str
;;; 1: '\0'
;;; FP
expand_while:
    INC depth
    PUSH %FP
    MOV %FP %SP
    SUB %SP 17
    STORE.8 [%FP - 1] 0
    MOV %R0 loop_id
    INC loop_id
    LEA %R1 [%FP - 9]
    CALL itoa_hex
    LEA current_loop_id_ptr [%FP - 9]

    CALL parse_op

    MOV %R0 loop_start_label
    CALL write
    LEA %R0 [%FP - 9]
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
        MOV %R2 error_syntax_error
        MOV %R3 .len(error_syntax_error)
        JMP exit1
    }

    STORE.8 [write_cursor] '\n'
    INC write_cursor
    MOV %R0 tab
    CALL write

    LOAD %R0 [%FP - 17]
    CALL write
    MOV %R0 loop_end_label
    CALL write
    LEA %R0 [%FP - 9]
    CALL write
expand_while_loop:
    LOAD.8 char [read_cursor]
    INC read_cursor
    @if == char '}' {
        JMP expand_while_loop_end
    }
    @if == char 64 {
        PUSH current_loop_id_ptr
        CALL handle_anchor
        POP current_loop_id_ptr
        JMP expand_while_loop
    }
    STORE.8 [write_cursor] char
    INC write_cursor
    JMP expand_while_loop
expand_while_loop_end:
    MOV %R0 jmp
    CALL write
    MOV %R0 loop_start_label
    CALL write
    LEA %R0 [%FP - 9]
    CALL write
    STORE.8 [write_cursor] '\n'
    INC write_cursor
    MOV %R0 tab
    CALL write
    
    MOV %R0 loop_end_label
    CALL write
    LEA %R0 [%FP - 9]
    CALL write
    STORE.8 [write_cursor] ':'
    INC write_cursor
    STORE.8 [write_cursor] '\n'
    INC write_cursor
    MOV %SP %FP
    POP %FP
    DEC depth
    RET



;;: expand_loop:
;;; SP
;;; 9 - 2: label id str
;;; 1: '\0'
;;; FP
expand_loop:
    INC depth
    PUSH %FP
    MOV %FP %SP
    SUB %SP 9
    MOV %R0 loop_id
    INC loop_id
    LEA %R1 [%FP - 9]
    CALL itoa_hex
    LEA current_loop_id_ptr [%FP - 9]

    MOV %R0 loop_start_label
    CALL write
    LEA %R0 [%FP - 9]
    CALL write
    STORE.8 [write_cursor] ':'
    INC write_cursor
    STORE.8 [write_cursor] '\n'
    INC write_cursor

    CALL bump
    LOAD.8 char [token_start]
    @if != char '{' {
        MOV %R2 error_syntax_error
        MOV %R3 .len(error_syntax_error)
        JMP exit1
    }
expand_loop_loop:
    LOAD.8 char [read_cursor]
    INC read_cursor
    @if == char '}' {
        JMP expand_loop_loop_end
    }
    @if == char 64 {
        PUSH current_loop_id_ptr
        CALL handle_anchor
        POP current_loop_id_ptr
        JMP expand_loop_loop
    }
    STORE.8 [write_cursor] char
    INC write_cursor
    JMP expand_loop_loop
expand_loop_loop_end:
    MOV %R0 jmp
    CALL write
    MOV %R0 loop_start_label
    CALL write
    LEA %R0 [%FP - 9]
    CALL write
    STORE.8 [write_cursor] '\n'
    INC write_cursor
    MOV %R0 tab
    CALL write
    
    MOV %R0 loop_end_label
    CALL write
    LEA %R0 [%FP - 9]
    CALL write
    STORE.8 [write_cursor] ':'
    INC write_cursor
    STORE.8 [write_cursor] '\n'
    INC write_cursor
    MOV %SP %FP
    POP %FP
    DEC depth
    RET

;;: expand_break:
expand_break:
    MOV %R0 jmp
    CALL write
    MOV %R0 loop_end_label
    CALL write
    MOV %R0 current_loop_id_ptr
    CALL write
    RET

;;: expand_continue:
expand_continue:
    MOV %R0 jmp
    CALL write
    MOV %R0 loop_start_label
    CALL write
    MOV %R0 current_loop_id_ptr
    CALL write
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
    HALT    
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
    MOV %R0 0
    HALT


;;: exit1:
;;; %R2 error_message
;;; %R3 length
exit1:
    MOV %R0 SYS_WRITE
    MOV %R1 STDERR
    SYSCALL
    MOV %R1 1
    HALT
