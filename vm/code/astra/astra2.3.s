.include "lib/syscall.s"
.include "lib/string.s"
.include "lib/stdio.s"

;;: define:
@define {
    ANCHOR 64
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
    
    t1 %R29
    t2 %R30
    t3 %R31
}

;;: string:
@string {
    output "out.s"
    tab "    "
    
    define "define"
    global_define "global_define"
    string "string"
    embed64 "embed64"
    if "if"
    else "}else{"
    when "when"
    while "while"
    loop "loop"
    break "break"
    continue "continue"
    allocate "allocate"
    prologue "prologue"
    epilogue "epilogue"
    
    v0 "v0"
    v1 "v1"
    v2 "v2"
    v3 "v3"
    v4 "v4"
    v5 "v5"
    v6 "v6"
    v7 "v7"
    v8 "v8"
    v9 "v9"
    fn "fn"
    
    eq "=="
    not_eq "!="
    greater ">"
    greater_eq ">="
    less "<"
    less_eq "<="
    
    cmp "CMP "
    jmp "JMP "
    jez "JEZ "
    jnz "JNZ "
    jgz "JGZ "
    jgez "JGEZ "
    jlz "JLZ "
    jlez "JLEZ "
    
    if_else_label "__IF_ELSE_"
    if_end_label "__IF_END_"
    
    dot_define ".define "
    dot_global_define ".global_define "
    dot_string ": .string "
    dot_embed64 ".embed64 "
    
    loop_start_label "__LOOP_START_"
    loop_end_label "__LOOP_END_"
    
    prologue_text "\n    PUSH %FP\n    MOV %FP %SP"
    prologue_text1 "PUSH %FP"
    prologue_text2 "MOV %FP %SP"
    
    epilogue_text "    MOV %SP %FP\n    POP %FP\n    RET"
    epilogue_text1 "MOV %SP %FP"
    epilogue_text2 "POP %FP"
    
    allocate_text "SUB %SP "
    value_text "[%FP - "
    value0_text "8"
    value1_text "16"
    value2_text "24"
    value3_text "32"
    value4_text "40"
    value5_text "48"
    value6_text "56"
    value7_text "64"
    value8_text "72"
    value9_text "80"
}

;;: error:
@string {
    error_unknown_anchor "error: unknown anchor\n"
    error_expect_string "error: expact string\n"
    error_unterminated_string_literal "error: unterminated string literal\n"
    error_syntax_error "error: syntax error\n"
    error_expect_left_brace "error: expect '{'\n"
    error_unknown_operator "error: unknown operator\n"
    error_expect_fn_name "error: expect fn name\n"
    error_expect_integer "error: expect integer\n"
}
    
;;: skip:
skip_loop:
    INC read_cursor
skip:
    LOAD.8 char [read_cursor]
    CMP char ' '
    JEZ skip_loop
    CMP char '\n'
    JEZ skip_loop
    CMP char '\t'
    JEZ skip_loop
    CMP char '\r'
    JEZ skip_loop
    RET
    
;;: itoa_hex:
;;; %R0: value
;;; %R1: ptr
itoa_hex:
    MOV t2 28
    @loop {
        MOV t1 %R0
        SHR t1 t2
        AND t1 15
        @if >= t1 10 {
            ADD t1 55
        }else{
            ADD t1 '0'
        }
        STORE.8 [%R1] t1
        INC %R1
        SUB t2 4
        @if < t2 0 {
            @break
        }
    }
    RET

;;: atoi:
;;; %R0: char*
atoi:
    MOV %R1 0
    @loop {
        LOAD.8 %R2 [%R0]
        
        @if == %R2 0 {
            @break
        }
        
        @if < %R2 '0' {
            @break
        }
        
        @if > %R2 '9' {
            @break
        }
        
        LEA %R3 [%R2 - 48]
        MUL %R1 10
        ADD %R1 %R3
        INC %R0
    }
    MOV %R0 %R1
    RET
    
;;: read_string:
read_string:
    CALL skip
    MOV t1 0
    LOAD.8 char [read_cursor]
    INC read_cursor
    @if != char 34 {
        MOV %R0 error_expect_string
        JMP exit1
    }
    STORE.8 [token_start] 34
    INC t1

    @loop {
        LOAD.8 char [read_cursor]
        INC read_cursor
        STORE.8 [token_start + t1] char
        INC t1
        @if == char 34 {
            @break
        }
        @if == char 0 {
            MOV %R0 error_unterminated_string_literal
            JMP exit1
        }
    }

    STORE.8 [token_start + t1] 0
    MOV token_size t1
    RET
    
;;: bump:
bump:
    CALL skip
    MOV token_size 0
    @loop {
        LOAD.8 char [read_cursor]
        INC read_cursor
        @if == char 32 {
            @break
        }
        @if == char '\n' {
            @break
        }
        @if == char '\r' {
            @break
        }
        @if == char '\t' {
            @break
        }
        @if == char 0 {
            @break
        }
        STORE.8 [token_start + token_size] char
        INC token_size
    }
    STORE.8 [token_start + token_size] 0
    RET

;;: write:
;;; %R0: char*
write:
    @loop {
        LOAD.8 t1 [%R0]
        INC %R0
        @if == t1 0 {
            @break
        }
        STORE.8 [write_cursor] t1
        INC write_cursor
    }
    RET

;;: write8:
;;; %R0: char*
write8:
    MOV t2 0
    @while < t2 8 {
        STORE.8 [write_cursor] [%R0 + t2]
        INC write_cursor
        INC t2
    }
    RET

;;: parse_op:
parse_op:
    MOV %R1 token_start
    CALL bump
    MOV %R0 eq
    CALL strcmp
    JEZ switch1_case1

    MOV %R0 not_eq
    CALL strcmp
    JEZ switch1_case2
    
    MOV %R0 greater
    CALL strcmp
    JEZ switch1_case3
    
    MOV %R0 greater_eq
    CALL strcmp
    JEZ switch1_case4
    
    MOV %R0 less
    CALL strcmp
    JEZ switch1_case5
    
    MOV %R0 less_eq
    CALL strcmp
    JEZ switch1_case6
    
    MOV %R0 error_unknown_operator
    JMP exit1
switch1_case1:
    STORE @v1 jnz
    JMP switch1_end
switch1_case2:
    STORE @v1 jez
    JMP switch1_end
switch1_case3:
    STORE @v1 jlez
    JMP switch1_end
switch1_case4:
    STORE @v1 jlz
    JMP switch1_end
switch1_case5:
    STORE @v1 jgez
    JMP switch1_end
switch1_case6:
    STORE @v1 jgz
switch1_end:
    RET


;;: expand_cmp:
expand_cmp:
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
    
    STORE.8 [write_cursor] '\n'
    INC write_cursor
    RET
    

;;: expand_tab:
expand_tab:
    MOV char 0
    MOV t3 depth
    @while < char t3 {
        MOV %R0 tab
        CALL write
        INC char
    }
    RET

    
;;: handle_anchor:
handle_anchor:
    CALL bump
    MOV %R1 token_start
    
    MOV %R0 define
    CALL strcmp
    @if == %R0 0 {
        MOV directive_str dot_define
        CALL expand_directive
        RET
    }

    MOV %r0 global_define
    CALL strcmp
    @if == %R0 0 {
        MOV directive_str dot_global_define
        CALL expand_directive
        RET
    }

    MOV %R0 string
    CALL strcmp
    @if == %R0 0 {
        CALL expand_string
        RET
    }

    MOV %R0 embed64
    CALL strcmp
    @if == %R0 0 {
        CALL expand_embed64
        RET
    }
    
    MOV %R0 if
    CALL strcmp
    @if == %R0 0 {
        CALL expand_if
        RET
    }
    
    MOV %R0 when
    CALL strcmp
    @if == %R0 0 {
        CALL expand_when
        RET
    }


    MOV %R0 while
    CALL strcmp
    @if == %R0 0 {
        CALL expand_while
        RET
    }

    MOV %R0 loop
    CALL strcmp
    @if == %R0 0 {
        CALL expand_loop
        RET
    }

    MOV %R0 break
    CALL strcmp
    @if == %R0 0 {
        CALL expand_break
        RET
    }

    MOV %R0 continue
    CALL strcmp
    @if == %R0 0 {
        CALL expand_continue
        RET
    }

    MOV %R0 fn
    CALL strcmp
    @if == %R0 0 {
        CALL expand_fn
        RET
    }

    MOV %R0 allocate
    CALL strcmp
    @if == %R0 0 {
        CALL expand_allocate
        RET
    }

    MOV %R0 prologue
    CALL strcmp
    @if == %R0 0 {
        MOV %R0 prologue
        CALL expand_prologue
        RET
    }
    
    MOV %R0 epilogue
    CALL strcmp
    @if == %R0 0 {
        MOV %R0 epilogue
        CALL expand_epilogue
        RET
    }

    MOV %R0 v0
    CALL strcmp
    @if == %R0 0 {
        MOV %R0 value0_text
        CALL expand_value
        RET
    }

    MOV %R0 v1
    CALL strcmp
    @if == %R0 0 {
        MOV %R0 value1_text
        CALL expand_value
        RET
    }

    MOV %R0 v2
    CALL strcmp
    @if == %R0 0 {
        MOV %R0 value2_text
        CALL expand_value
        RET
    }

    MOV %R0 v3
    CALL strcmp
    @if == %R0 0 {
        MOV %R0 value3_text
        CALL expand_value
        RET
    }

    MOV %R0 v4
    CALL strcmp
    @if == %R0 0 {
        MOV %R0 value4_text
        CALL expand_value
        RET
    }

    MOV %R0 v5
    CALL strcmp
    @if == %R0 0 {
        MOV %R0 value5_text
        CALL expand_value
        RET
    }

    MOV %R0 v6
    CALL strcmp
    @if == %R0 0 {
        MOV %R0 value6_text
        CALL expand_value
        RET
    }

    MOV %R0 v7
    CALL strcmp
    @if == %R0 0 {
        MOV %R0 value7_text
        CALL expand_value
        RET
    }

    MOV %R0 v8
    CALL strcmp
    @if == %R0 0 {
        MOV %R0 value8_text
        CALL expand_value
        RET
    }

    MOV %R0 v9
    CALL strcmp
    @if == %R0 0 {
        MOV %R0 value9_text
        CALL expand_value
        RET
    }


    MOV %R0 error_unknown_anchor
    JMP exit1

;;: expand_directive:
expand_directive:
    CALL bump
    @when != CMP.8 [token_start] 123 {
        MOV %R0 error_expect_left_brace
        JNZ exit1
    }
    @loop {
        CALL bump
        @when == CMP.8 [token_start] '}' {
            @break
        }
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
    }
    RET

;;: expand_string:
expand_string:  
    CALL bump
    @when != CMP.8 [token_start] 123 {
        MOV %R0 error_expect_left_brace
        JNZ exit1
    }
    @loop {
        CALL bump
        @when == CMP.8 [token_start] '}' {
            @break
        }
        MOV %R0 token_start
        CALL write

        MOV %R0 dot_string
        CALL write

        CALL read_string
        MOV %R0 token_start
        CALL write
        STORE.8 [write_cursor] '\n'
        INC write_cursor
    }
    RET

;;: expand_embed64:
expand_embed64:
    CALL bump
    CMP.8 [token_start] '{'
    MOV %R2 error_expect_left_brace
    MOV %R3 .len(error_expect_left_brace)
    JNZ exit1
expand_embed64_loop:
    CALL bump
    CMP.8 [token_start] '}'
    JEZ expand_embed64_end
    MOV %R0 dot_embed64
    CALL write

    MOV %R0 token_start
    CALL write
    STORE.8 [write_cursor] '\n'
    INC write_cursor
    JMP expand_embed64_loop
expand_embed64_end:
    RET
    
;;: expand_if:
;;; SP
;;; 16 - 9: inst str ptr
;;; 8 - 0: label id str
;;; FP
@fn expand_if {
    @allocate 2
    INC depth
    MOV %R0 if_id
    INC if_id
    LEA %R1 @v0
    CALL itoa_hex
    CALL parse_op

    CALL expand_cmp

expand_if_inner:    

    CALL bump
    CMP.8 [token_start] '{'
    MOV %R2 error_expect_left_brace
    MOV %R3 .len(error_expect_left_brace)
    JNZ exit1

    CALL expand_tab
    
    LOAD %R0 @v1
    CALL write

    MOV %R0 if_else_label
    CALL write
    LEA %R0 @v0
    CALL write8

    @loop {
        LOAD.8 char [read_cursor]
        @if == char '}' {
            CALL bump
            @if == token_size 1 {
                @break
            }
            JMP expand_else
        }
        INC read_cursor
        @if == char ANCHOR {
            CALL handle_anchor
            @continue
        }
        STORE.8 [write_cursor] char
        INC write_cursor
    }

    MOV %R0 if_else_label
    CALL write
    LEA %R0 @v0
    CALL write8
    STORE.8 [write_cursor] ':'
    INC write_cursor
    DEC depth
}
    
;;: expand_else:
expand_else:
    MOV %R0 else
    MOV %R1 token_start
    CALL strcmp
    MOV %R2 error_syntax_error
    MOV %R3 .len(error_syntax_error)
    JNZ exit1

    CALL expand_tab

    MOV %R0 jmp
    CALL write
    MOV %R0 if_end_label
    CALL write
    LEA %R0 @v0
    CALL write8

    STORE.8 [write_cursor] '\n'
    INC write_cursor
    
    CALL expand_tab
    
    MOV %R0 if_else_label
    CALL write
    LEA %R0 @v0
    CALL write8
    STORE.8 [write_cursor] ':'
    INC write_cursor

    @loop {
        LOAD.8 char [read_cursor]
        INC read_cursor
        @if == char '}' {
            @break
        }
        @if == char ANCHOR {
            CALL handle_anchor
            @continue
        }
        STORE.8 [write_cursor] char
        INC write_cursor
    }
    
    MOV %R0 if_end_label
    CALL write
    LEA %R0 @v0
    CALL write8
    STORE.8 [write_cursor] ':'
    INC write_cursor
    DEC depth
    MOV %SP %FP
    POP %FP
    RET

@fn expand_when {
    @allocate 2
    INC depth
    MOV %R0 if_id
    INC if_id
    LEA %R1 @v0
    CALL itoa_hex
    CALL parse_op

    CALL skip
    MOV t1 0
    @loop {
        LOAD.8 char [read_cursor]
        @if == char '{' {
            @break
        }
        INC read_cursor
        STORE.8 [token_start + t1] char
        INC t1
    }
    STORE.8 [token_start + t1] '\n'
    STORE.8 [token_start + t1 + 1] 0

    MOV %R0 token_start
    CALL write

    JMP expand_if_inner
}


    
;;: expand_while:
@fn expand_while {
    @allocate 2
    INC depth
    MOV %R0 loop_id
    INC loop_id
    LEA %R1 @v0
    CALL itoa_hex
    LEA current_loop_id_ptr @v0

    CALL parse_op

    MOV %R0 loop_start_label
    CALL write
    LEA %R0 @v0
    CALL write8
    STORE.8 [write_cursor] ':'
    INC write_cursor
    STORE.8 [write_cursor] '\n'
    INC write_cursor

    CALL expand_tab
    CALL expand_cmp

    CALL bump
    CMP.8 [token_start] '{'
    MOV %R2 error_expect_left_brace
    MOV %R3 .len(error_expect_left_brace)
    JNZ exit1

    CALL expand_tab

    LOAD %R0 @v1
    CALL write
    MOV %R0 loop_end_label
    CALL write
    LEA %R0 @v0
    CALL write8

    @loop {
        LOAD.8 char [read_cursor]
        INC read_cursor
        @if == char '}' {
            @break
        }
        @if == char ANCHOR {
            PUSH current_loop_id_ptr
            CALL handle_anchor
            POP current_loop_id_ptr
            @continue
        }
        STORE.8 [write_cursor] char
        INC write_cursor
    }

    MOV %R0 jmp
    CALL write
    MOV %R0 loop_start_label
    CALL write
    LEA %R0 @v0
    CALL write8
    STORE.8 [write_cursor] '\n'
    INC write_cursor

    CALL expand_tab
    MOV %R0 loop_end_label
    CALL write
    LEA %R0 @v0
    CALL write8
    STORE.8 [write_cursor] ':'
    INC write_cursor
    DEC depth
}

;;: expand_loop:
@fn expand_loop {
    @allocate 1
    INC depth
    MOV %R0 loop_id
    INC loop_id
    LEA %R1 @v0
    CALL itoa_hex
    LEA current_loop_id_ptr @v0

    MOV %R0 loop_start_label
    CALL write
    LEA %R0 @v0
    CALL write8
    STORE.8 [write_cursor] ':'
    INC write_cursor

    CALL bump
    CMP.8 [token_start] '{'
    MOV %R2 error_expect_left_brace
    MOV %R3 .len(error_expect_left_brace)
    JNZ exit1

    @loop {
        LOAD.8 char [read_cursor]
        INC read_cursor
        @if == char '}' {
            @break
        }
        @if == char ANCHOR {
            PUSH current_loop_id_ptr
            CALL handle_anchor
            POP current_loop_id_ptr
            @continue
        }
        STORE.8 [write_cursor] char
        INC write_cursor
    }

    MOV %R0 jmp
    CALL write
    MOV %R0 loop_start_label
    CALL write
    LEA %R0 @v0
    CALL write8
    STORE.8 [write_cursor] '\n'
    INC write_cursor

    CALL expand_tab
    MOV %R0 loop_end_label
    CALL write
    LEA %R0 @v0
    CALL write8
    STORE.8 [write_cursor] ':'
    INC write_cursor
    DEC depth
}

;;: expand_break:
expand_break:
    MOV %R0 jmp
    CALL write
    MOV %R0 loop_end_label
    CALL write
    MOV %R0 current_loop_id_ptr
    CALL write8
    RET

;;: expand_continue:
expand_continue:
    MOV %R0 jmp
    CALL write
    MOV %R0 loop_start_label
    CALL write
    MOV %R0 current_loop_id_ptr
    CALL write8
    RET

;;: expand_fn:
@fn expand_fn {
    CALL bump
    CMP.8 [token_start] '{'
    MOV %R2 error_expect_fn_name
    MOV %R3 .len(error_expect_fn_name)
    JEZ exit1

    MOV %R0 token_start
    CALL write
    
    STORE.8 [write_cursor] ':'
    INC write_cursor
    MOV %R0 prologue_text
    CALL write

    CALL bump
    CMP.8 [token_start] '{'
    MOV %R2 error_expect_left_brace
    MOV %R3 .len(error_expect_left_brace)
    JNZ exit1

    @loop {
        LOAD.8 char [read_cursor]
        INC read_cursor
        @if == char '}' {
            @break
        }
        @if == char ANCHOR {
            CALL handle_anchor
            @continue
        }
        STORE.8 [write_cursor] char
        INC write_cursor
    }

    MOV %R0 epilogue_text
    CALL write
}

;;: expand_allocate:
expand_allocate:
    MOV %R0 allocate_text
    CALL write
    
    CALL bump
    MOV %R0 token_start
    CALL atoi
    TEST %R0 %R0
    MOV %R2 error_expect_integer
    MOV %R3 .len(error_expect_integer)
    JEZ exit1

    @loop {
        @if == %R0 1 {
            MOV %R0 value0_text
            @break
        }

        @if == %R0 2 {
            MOV %R0 value1_text
            @break
        }

        @if == %R0 3 {
            MOV %R0 value2_text
            @break
        }

        @if == %R0 4 {
            MOV %R0 value3_text
            @break
        }

        @if == %R0 5 {
            MOV %R0 value4_text
            @break
        }
    
        @if == %R0 6 {
            MOV %R0 value5_text
            @break
        }

        @if == %R0 7 {
            MOV %R0 value6_text
            @break
        }

        @if == %R0 8 {
            MOV %R0 value7_text
            @break
        }

        @if == %R0 9 {
            MOV %R0 value8_text
            @break
        }

        @if == %R0 10 {
            MOV %R0 value9_text
            @break
        }

    @break
    }
    
    CALL write
    RET
    
;;: expand_prologue:
expand_prologue:  
    MOV %R0 prologue_text1
    CALL write
    STORE.8 [write_cursor] '\n'
    INC write_cursor
    MOV %R0 tab
    CALL write
    CALL expand_tab
    MOV %R0 prologue_text2
    CALL write
    RET
    
;;: expand_epilogue:
expand_epilogue:  
    MOV %R0 epilogue_text1
    CALL write
    STORE.8 [write_cursor] '\n'
    INC write_cursor
    MOV %R0 tab
    CALL write
    CALL expand_tab
    MOV %R0 epilogue_text2
    CALL write
    RET

;;: expand_value:
expand_value:
    PUSH %R0
    MOV %R0 value_text
    CALL write
    POP %R0
    CALL write
    STORE.8 [write_cursor] ']'
    INC write_cursor
    STORE.8 [write_cursor] ' '
    INC write_cursor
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

    @loop {
        LOAD.8 char [read_cursor]
        INC read_cursor
        @if == char ANCHOR {
            CALL handle_anchor
            @continue
        }
        STORE.8 [write_cursor] char
        INC write_cursor
        @if == char 0 {
            @break
        }
    }
    
    MOV %R0 SYS_OPEN
    MOV %R1 output
    MOV %R2 .len(output)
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
;;; %R2: char*
;;; %R3: length
exit1:
    CALL eprint
    MOV %R1 1
    HALT
