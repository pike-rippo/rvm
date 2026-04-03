.include "lib/syscall.s"
.include "lib/string.s"
.include "lib/stdio.s"

    
;;: const:
@define {
    ANCHOR 64
    BUFFER_SIZE 0x10_000
    TOKEN_SIZE 0x100
}


;;: define:
@define {
    TOKEN_START %R10
    SRC_START %R11
    OUT_START %R12

    current_loop_id_ptr %R25
    loop_id %R26
    if_id %R27
    directive_str %R28
    token_size %R29
    write_cursor %R30
    read_cursor %R31
}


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
    
    prologue_text "\nPUSH %FP\nMOV %FP %SP"
    prologue_text1 "PUSH %FP"
    prologue_text2 "MOV %FP %SP"
    
    epilogue_text "MOV %SP %FP\nPOP %FP\nRET"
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
    err_expect_filename "error: expect filename\n"
    err_cannot_open_file "error: cannot open file\n"
    err_src_file_overflow "error: file overflow\n"
    err_unterminated_string_literal "error: unterminated string literal\n"
    err_unterminated_memory_access "error: unterminated memory access\n"
    err_expect_left_brace "error: expect '{'\n"
    err_invalid_operator "error: invalid operator\n"
    err_expect_fn_name "error: expect fn name\n"
    err_syntax_error "error: syntax error\n"
    err_expect_integer "syntax error: expect integer\n"
    err_unknown_anchor "error: unknown anchor\n"
    err_unknown_operator "error: unknown operator\n"
}

;;: write:
;;; %R0: char*
write:
    PUSH %R1
    @loop {
        LOAD.8 %R1 [%R0]
        INC %R0
        @when == TEST %R1 %R1 {
            @break
        }
        STORE.8 [write_cursor] %R1
        INC write_cursor
    }
    POP %R1
    RET

    
;;: write8:
;;; %R0: char*
write8:
    PUSH %R1
    MOV %R1 0
    @while < %R1 8 {
        STORE.8 [write_cursor + %R1] [%R0 + %R1]
        INC %R1
    }
    ADD write_cursor 8
    POP %R1
    RET


;;: itoa_hex:
;;; %R0: value
;;; %R1: ptr
itoa_hex:
    PUSH %R2
    PUSH %R3 
    MOV %R3 28
    @loop {
        MOV %R2 %R0
        SHR %R2 %R3
        AND %R2 15
        @if >= %R2 10 {
            ADD %R2 55
        }else{
            ADD %R2 '0'
        }
        STORE.8 [%R1] %R2
        INC %R1
        SUB %R3 4
        @if < %R3 0 {
            @break
        }
    }
    POP %R3
    POP %R2
    RET


;;: atoi:
;;; %R0: char*
atoi:
    PUSH %R1
    PUSH %R2
    PUSH %R3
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
    POP %R3
    POP %R2
    POP %R1
    RET


;;: parse_op:
parse_op:
    MOV %R1 TOKEN_START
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
    
    MOV %R0 err_unknown_operator
    MOV %R1 parse_op
    JMP exit1
switch1_case1:
    MOV %R0 jnz
    JMP switch1_end
switch1_case2:
    MOV %R0 jez
    JMP switch1_end
switch1_case3:
    MOV %R0 jlez
    JMP switch1_end
switch1_case4:
    MOV %R0 jlz
    JMP switch1_end
switch1_case5:
    MOV %R0 jgez
    JMP switch1_end
switch1_case6:
    MOV %R0 jgz
switch1_end:
    RET

    

;;: === lex === :;;
    
skip_loop:
    INC read_cursor
skip:
    LOAD.8 %R0 [read_cursor]
    CMP %R0 ' '
    JEZ skip_loop
    CMP %R0 '\n'
    JEZ skip_loop
    CMP %R0 '\t'
    JEZ skip_loop
    CMP %R0 '\r'
    JEZ skip_loop
    RET

;;: bump:
bump:
    CALL skip
    MOV token_size 0
    LOAD.8 %R0 [read_cursor]

    @if == %R0 34 {
        CALL bump_string
        RET
    }
    @if == %R0 39 {
        CALL bump_char
        RET
    }
    @if == %R0 '[' {
        CALL bump_mem
        RET
    }

    @loop {
        LOAD.8 %R0 [read_cursor]
        INC read_cursor
        @if == %R0 32 {
            @break
        }
        @if == %R0 '\n' {
            @break
        }
        @if == %R0 '\r' {
            @break
        }
        @if == %R0 '\t' {
            @break
        }
        @if == %R0 0 {
            @break
        }
        STORE.8 [TOKEN_START + token_size] %R0
        INC token_size
    }
    STORE.8 [TOKEN_START + token_size] 0
    RET


;;: bump_string:
bump_string:
    @loop {
        LOAD.8 %R0 [read_cursor]
        INC read_cursor
        STORE.8 [TOKEN_START + token_size] %R0
        INC token_size
        @if == %R0 92 {
            LOAD.8 %R0 [read_cursor]
            INC read_cursor
            STORE.8 [TOKEN_START + token_size] %R0
            INC token_size
            @continue
        }
        @if == %R0 34 {
            STORE.8 [TOKEN_START + token_size] 0
            RET
        }
        @when == TEST %R0 %R0 {
            MOV %R0 err_unterminated_string_literal
            MOV %R1 bump_string
            JMP exit1
        }
    }


;;: bump_char:
bump_char:
    LOAD.8 %R0 [read_cursor]
    INC read_cursor
    STORE.8 [TOKEN_START + token_size] %R0
    INC token_size

    LOAD.8 %R0 [read_cursor]
    INC read_cursor
    STORE.8 [TOKEN_START + token_size] %R0
    INC token_size

    @when == CMP %R0 92 {
        LOAD.8 %R0 [read_cursor]
        INC read_cursor
        STORE.8 [TOKEN_START + token_size] %R0
        INC token_size
    }

    LOAD.8 %R0 [read_cursor]
    INC read_cursor
    STORE.8 [TOKEN_START + token_size] %R0
    INC token_size

    @if != %R0 39 {
        MOV %R0 err_unterminated_string_literal
        MOV %R1 bump_char
        JMP exit1
    }
    RET
    

;;: bump_mem:
bump_mem:
    @loop {
        LOAD.8 %R0 [read_cursor]
        INC read_cursor
        STORE.8 [TOKEN_START + token_size] %R0
        INC token_size
        @if == %R0 ']' {
            STORE.8 [TOKEN_START + token_size] 0
            RET
        }
        @when == TEST %R0 %R0 {
            MOV %R0 err_unterminated_memory_access
            MOV %R1 bump_string
            JMP exit1
        }
    }

    
    
    
;;: === anchor === :;;

;;: handle_anchor:
handle_anchor:
    CALL bump
    MOV %R1 TOKEN_START
    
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

    MOV %R0 err_unknown_anchor
    MOV %R1 handle_anchor
    JMP exit1


;;: expand_cmp:
expand_cmp:
    MOV %R0 cmp
    CALL write

    CALL bump
    MOV %R0 TOKEN_START
    CALL write

    STORE.8 [write_cursor] ' '
    INC write_cursor

    CALL bump
    MOV %R0 TOKEN_START
    CALL write
    
    ;; STORE.8 [write_cursor] '\n'
    ;; INC write_cursor
    RET

    

;;: expand_directive:
expand_directive:
    CALL bump
    @when != CMP.8 [TOKEN_START] 123 {
        MOV %R0 err_expect_left_brace
        MOV %R1 expand_directive
        JNZ exit1
    }
    @loop {
        CALL bump
        @when == CMP.8 [TOKEN_START] '}' {
            @break
        }
        MOV %R0 directive_str
        CALL write
    
        MOV %R0 TOKEN_START
        CALL write
        STORE.8 [write_cursor] ' '
        INC write_cursor

        CALL bump
        MOV %R0 TOKEN_START
        CALL write
        STORE.8 [write_cursor] '\n'
        INC write_cursor
    }
    RET

    
;;: expand_string:
expand_string:  
    CALL bump
    @when != CMP.8 [TOKEN_START] 123 {
        MOV %R0 err_expect_left_brace
        MOV %R1 expand_string
        JNZ exit1
    }
    @loop {
        CALL bump
        @when == CMP.8 [TOKEN_START] '}' {
            @break
        }
        MOV %R0 TOKEN_START
        CALL write

        MOV %R0 dot_string
        CALL write

        CALL bump_string
        MOV %R0 TOKEN_START
        CALL write
        STORE.8 [write_cursor] '\n'
        INC write_cursor
    }
    RET


;;: expand_embed64:
expand_embed64:
    CALL bump
    @when != CMP.8 [TOKEN_START] 123 {
        MOV %R0 err_expect_left_brace
        MOV %R1 expand_embed64
        JMP exit1
    }
    @loop {
        CALL bump
        @when == CMP.8 [TOKEN_START] '}' {
            @break
        }
        MOV %R0 dot_embed64
        CALL write

        MOV %R0 TOKEN_START
        CALL write
        STORE.8 [write_cursor] '\n'
        INC write_cursor
    }
    RET


;;: if_read_loop:
if_read_loop:
    @loop {
        LOAD.8 %R0 [read_cursor]
        @if == %R0 '}' {
            CALL bump
            @if == token_size 1 {
                STORE.8 [write_cursor] '\n'
                INC write_cursor
                @break
            }
            JMP expand_else
        }
        INC read_cursor
        @if == %R0 ANCHOR {
            CALL handle_anchor
            @continue
        }
        STORE.8 [write_cursor] %R0
        INC write_cursor
    }
    RET

;;: expand_if:
expand_if:
    @prologue
    @allocate 1
    MOV %R0 if_id
    INC if_id
    LEA %R1 @v0
    CALL itoa_hex
    CALL parse_op
    PUSH %R0

    CALL expand_cmp
    POP %R0
    
expand_if_inner:

    PUSH %R0
    CALL bump
    @when != CMP.8 [TOKEN_START] 123 {
        MOV %R0 err_expect_left_brace
        MOV %R1 expand_if
        JMP exit1
    }
    STORE.8 [write_cursor] '\n'
    INC write_cursor

    POP %R0
    CALL write

    MOV %R0 if_else_label
    CALL write
    LEA %R0 @v0
    CALL write8
    STORE.8 [write_cursor] '\n'
    INC write_cursor

    CALL if_read_loop
    
    MOV %R0 if_else_label
    CALL write
    LEA %R0 @v0
    CALL write8
    STORE.8 [write_cursor] ':'
    INC write_cursor
    @epilogue
    RET


;;: expand_else:
expand_else:
    MOV %R0 else
    MOV %R1 TOKEN_START
    CALL strcmp
    @if != %R0 0 {
        MOV %R0 err_syntax_error
        MOV %R1 expand_else
        JMP exit1
    }

    MOV %R0 jmp
    CALL write
    MOV %R0 if_end_label
    CALL write
    LEA %R0 @v0
    CALL write8

    STORE.8 [write_cursor] '\n'
    INC write_cursor
    
    MOV %R0 if_else_label
    CALL write
    LEA %R0 @v0
    CALL write8
    STORE.8 [write_cursor] ':'
    INC write_cursor

    CALL if_read_loop
    
    MOV %R0 if_end_label
    CALL write
    LEA %R0 @v0
    CALL write8
    STORE.8 [write_cursor] ':'
    INC write_cursor
    @epilogue
    RET


;;: expand_when:
expand_when:
    @prologue
    @allocate 1
    MOV %R0 if_id
    INC if_id
    LEA %R1 @v0
    CALL itoa_hex
    CALL parse_op
    PUSH %R0

    @loop {
        CALL skip
        @when == CMP.8 [read_cursor] 123 {
            POP %R0
            JMP expand_if_inner
        }
        CALL bump
        MOV %R0 TOKEN_START
        CALL write
        STORE.8 [write_cursor] ' '
        INC write_cursor
    }
    

;;: loop_read_loop:
loop_read_loop:
    @loop {
        LOAD.8 %R0 [read_cursor]
        INC read_cursor
        @if == %R0 '}' {
            STORE.8 [write_cursor] '\n'
            INC write_cursor
            @break
        }
        @if == %R0 ANCHOR {
            PUSH current_loop_id_ptr
            CALL handle_anchor
            POP current_loop_id_ptr
            @continue
        }
        STORE.8 [write_cursor] %R0
        INC write_cursor
    }   
    RET


;;: expand_while:
expand_while:
    @prologue
    @allocate 1
    MOV %R0 loop_id
    INC loop_id
    LEA %R1 @v0
    CALL itoa_hex
    LEA current_loop_id_ptr @v0
    CALL parse_op
    PUSH %R0

    MOV %R0 loop_start_label
    CALL write
    LEA %R0 @v0
    CALL write8
    STORE.8 [write_cursor] ':'
    INC write_cursor
    STORE.8 [write_cursor] '\n'
    INC write_cursor

    CALL expand_cmp
    STORE.8 [write_cursor] '\n'
    INC write_cursor

    CALL bump
    @when == CMP.8 [read_cursor] 123 {
        MOV %R0 err_expect_left_brace
        MOV %R1 expand_while
        JMP exit1
    }

    POP %R0
    CALL write
    MOV %R0 loop_end_label
    CALL write
    LEA %R0 @v0
    CALL write8

    CALL loop_read_loop

    MOV %R0 jmp
    CALL write
    MOV %R0 loop_start_label
    CALL write
    LEA %R0 @v0
    CALL write8
    STORE.8 [write_cursor] '\n'
    INC write_cursor

    MOV %R0 loop_end_label
    CALL write
    LEA %R0 @v0
    CALL write8
    STORE.8 [write_cursor] ':'
    INC write_cursor
    @epilogue
    RET


;;: expand_loop:
expand_loop:
    @prologue
    @allocate 1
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
    ;; STORE.8 [write_cursor] '\n'
    ;; INC write_cursor

    CALL bump
    @when != CMP.8 [TOKEN_START] 123 {
        MOV %R0 err_expect_left_brace
        MOV %R1 expand_while
        JMP exit1
    }

    CALL loop_read_loop

    MOV %R0 jmp
    CALL write
    MOV %R0 loop_start_label
    CALL write
    LEA %R0 @v0
    CALL write8
    STORE.8 [write_cursor] '\n'
    INC write_cursor

    MOV %R0 loop_end_label
    CALL write
    LEA %R0 @v0
    CALL write8
    STORE.8 [write_cursor] ':'
    INC write_cursor
    @epilogue
    RET

    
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
expand_fn:
    CALL bump
    @when == CMP.8 [TOKEN_START] 123 {
        MOV %R0 err_expect_fn_name
        MOV %R1 expand_fn
        JMP exit1
    }

    MOV %R0 TOKEN_START
    CALL write
    
    STORE.8 [write_cursor] ':'
    INC write_cursor
    MOV %R0 prologue_text
    CALL write

    CALL bump
    @when != CMP.8 [TOKEN_START] 123 {
        MOV %R0 err_expect_left_brace
        MOV %R1 expand_fn
        JMP exit1
    }

    @loop {
        LOAD.8 %R0 [read_cursor]
        INC read_cursor
        @if == %R0 '}' {
            @break
        }
        @if == %R0 ANCHOR {
            CALL handle_anchor
            @continue
        }
        STORE.8 [write_cursor] %R0
        INC write_cursor
    }

    MOV %R0 epilogue_text
    CALL write
    RET


;;: expand_allocate:
expand_allocate:
    MOV %R0 allocate_text
    CALL write
    
    CALL bump
    MOV %R0 TOKEN_START
    CALL atoi
    TEST %R0 %R0
    @when == TEST %R0 %R0 {
        MOV %R0 err_expect_integer
        MOV %R1 expand_allocate
        JMP exit1
    }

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




    
;;: === main === :;;
    
main:
    CALL init
    CALL transpile
    
    ;; MOV read_cu rsor OUT_START
    ;; MOV write_cursor SRC_START
    
    ;; CALL transpile
    CALL emit
    HALT


init:
    CALL allocate_token_buffer
    CALL allocate_src_buffer
    CALL allocate_out_buffer
    CALL expand_src_file
    RET
    

allocate_token_buffer:
    MOV %R0 SYS_SBRK
    MOV %R1 TOKEN_SIZE
    SYSCALL
    MOV TOKEN_START %R0
    RET
    

allocate_src_buffer:
    MOV %R0 SYS_MMAP
    MOV %R1 BUFFER_SIZE
    SYSCALL
    MOV SRC_START %R0
    MOV read_cursor %R0
    RET
    

allocate_out_buffer:
    MOV %R0 SYS_MMAP
    MOV %R1 BUFFER_SIZE
    SYSCALL
    MOV OUT_START %R0
    MOV write_cursor %R0
    RET


expand_src_file:
    LOAD %R0 @v0
    @if != %R0 2 {
        MOV %R0 err_expect_filename
        MOV %R1 expand_src_file
        JMP exit1
    }

    LOAD %R0 @v1
    CALL strlen
    MOV %R2 %R0

    MOV %R0 SYS_OPEN
    LOAD %R1 @v1
    MOV %R3 O_READ_ONLY
    SYSCALL

    @when == CMP.i8 %R0 -1 {
        MOV %R0 err_cannot_open_file
        MOV %R1 expand_src_file
        JMP exit1
    }

    MOV %R1 %R0
    MOV %R0 SYS_READ
    MOV %R2 read_cursor
    MOV %R3 BUFFER_SIZE
    SYSCALL

    @if == %R0 BUFFER_SIZE {
        MOV %R0 err_src_file_overflow
        MOV %R1 expand_src_file
        JMP exit1
    }

    MOV %R0 SYS_CLOSE
    SYSCALL

    RET


transpile:
    @loop {
        LOAD.8 %R0 [read_cursor]
        INC read_cursor
        @if == %R0 ANCHOR {
            CALL handle_anchor
            @continue
        }
        STORE.8 [write_cursor] %R0
        INC write_cursor
        @when == TEST %R0 %R0 {
            @break
        }
    }
    RET


emit:
    MOV %R0 SYS_OPEN
    MOV %R1 output
    MOV %R2 .len(output)
    MOV %R3 O_WRITE_ONLY
    OR %R3 O_CREATE
    OR %R3 O_TRUNCATE
    SYSCALL

    MOV %R1 %R0
    MOV %R0 SYS_WRITE
    MOV %R2 OUT_START
    LEA %R3 [write_cursor - OUT_START - 1]
    SYSCALL

    MOV %R0 SYS_CLOSE
    SYSCALL
    MOV %R0 0
    RET



exit1:
    CALL eprint
    MOV %R0 1
    HALT
