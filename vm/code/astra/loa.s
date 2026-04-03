.include "lib/syscall.s"
.include "lib/string.s"
.include "lib/stdout.s"

@define {
    SRC_SIZE    32568
    HEAP_SIZE   32568
    TOKEN_SIZE  1024
    BUFFER_SIZE 2048
}

@define {
    NIL 0

    CAR_OFFSET  0
    CDR_OFFSET  8
    PTR_SIZE    8
    NUMBER_SIZE 8
    
    TYPE_MASK     0b111
    NUMBER_TAG    0b000
    STRING_TAG    0b001
    SYMBOL_TAG    0b010
    CONS_TAG      0b011
    SPECIAL_TAG   0b100
    PRIMITIVE_TAG 0b101
    CLOSURE_TAG   0b110
    MACRO_TAG     0b111
}
    
@define {
    TOKEN_START       %R10
    BUFFER_START      %R11
    VALUE_HEAP_START  %R12
    PTR_HEAP_START    %R13
    ENV_START         %R14
    SPECIAL_ENV_START %R15
    GLOVAL_T          %R16
    POINTER_MASK      %R17

    buffer_cursor     %R26
    char              %R27
    read_cursor       %R28
    token_size        %R29
    value_heap_head   %R30
    ptr_heap_head     %R31
}
    
@string {
    nil "NIL"
    t "T"
    dot " . "
}

;;: primitive_string
@string {
    primitive "<PRIMITIVE>"
    exit      "exit"

    atom "atom"
    eq   "eq"
    car  "car"
    cdr  "cdr"
    cons "cons"

    add "+"
    mul "*"
    sub "-"
    div "/"
}
    
;;: special_form_string
@string {
    special "<SPECIAL>"
    closure "<CLOSURE>"

    if     "if"
    cond   "cond"
    quote  "quote"
    lambda "lambda"
    define "define"
    macro  "macro"
}
    
;;: error:
@string {
    err_expect_filename "usage: loa <filename>\n"
    err_cannot_open_file "system error: cannot open file\n"
    err_unexpect_right_paren "syntax error: unexpect ')'\n"
    err_unterminated_string_literal "syntax error: unterminated string literal\n"
    err_expect_number "syntax error: expect number\n"
    err_not_defined_symbol "runtime error: not defined symbol\n"
    err_expect_primitive "syntax error: expect primitive\n"
    err_expect_conscell "syntax error: expect conscell\n"
    err_expect_symbol "syntax error: expect symbol\n"
    err_expect_at_least_2_args "syntax error: expect at least 2 arguments\n"

    unimplemented "unimplemented\n"
    unreachable "unreachable\n"
}


;;: eval:
eval:
    @if == %R0 NIL {
        RET
    }

    MOV %R1 %R0
    AND %R1 TYPE_MASK
    
    @if == %R1 NUMBER_TAG {
        RET
    }

    @if == %R1 STRING_TAG {
        RET
    }

    @if == %R1 SYMBOL_TAG {
        AND %R0 POINTER_MASK
        PUSH %R0

        MOV %R1 nil
        CALL strcmp
        @when == TEST %R0 %R0 {
            POP %ZR
            MOV %R0 NIL
            RET
        }
    
        POP %R0
        MOV %R1 ENV_START
        CALL lookup_value
        @if == %R0 NIL {
            MOV %R0 err_not_defined_symbol
            MOV %R1 eval
            JMP exit1
        }
        RET
    }

    @if == %R1 CONS_TAG {
        AND %R0 POINTER_MASK
        PUSH %R0
        LOAD %R0 [%R0]

        PUSH %R0
        AND %R0 POINTER_MASK
        MOV %R1 SPECIAL_ENV_START
        CALL lookup_value
        @if != %R0 NIL {
            AND %R0 POINTER_MASK
            MOV %R1 [%R0]
            POP %ZR
            POP %R0
            LOAD %R0 [%R0 + CDR_OFFSET]
            CALL %R1
            RET
        }
        POP %R0
        CALL eval
        PUSH %R0

        LOAD %R0 [%SP + 8]
        LOAD %R0 [%R0 + CDR_OFFSET]
        CALL evlis

        MOV %R1 %R0
        POP %R0
        POP %ZR
        CALL apply
        RET
    }

    MOV %R2 %R0
    MOV %R3 %R1
    MOV %R0 unimplemented
    MOV %R1 eval
    JMP exit1
    

;;: apply:
apply:
    PUSH %R0
    AND %R0 TYPE_MASK

    @if == %R0 SPECIAL_TAG {
        POP %R0
        AND %R0 POINTER_MASK
        STORE @v0 [%R0]
        MOV %R0 %R1
        CALL @v0
        RET
    }

    @if == %R0 PRIMITIVE_TAG {
        POP %R0
        AND %R0 POINTER_MASK
        STORE @v0 [%R0]
        MOV %R0 %R1
        CALL @v0
        RET
    }

    @if == %R0 CLOSURE_TAG {
        POP %R0
        AND %R0 POINTER_MASK

        @prologue
        @allocate 3
        ;; params
        STORE @v0 [%R0]
        ;; body
        STORE @v1 [%R0 + 8]
        ;; env
        STORE @v2 [%R0 + 16]

        LOAD %R0 @v0
        LOAD %R2 @v2
        CALL pair_up_args

        PUSH ENV_START
        MOV ENV_START %R0

        LOAD %R0 @v1
        AND %R0 POINTER_MASK
        LOAD %R0 [%R0]
        CALL eval

        POP ENV_START
        @epilogue
        RET
    }

    MOV %R0 unimplemented
    MOV %R1 apply
    LOAD %R2 @v0
    JMP exit1


;;: pair_up_args:
;;; %R0: params
;;; %R1: args
;;; %R2: env
@fn pair_up_args {
    @allocate 3
    STORE @v0 %R0
    STORE @v1 %R1
    STORE @v2 %R2

    @loop {
        LOAD %R0 @v0
        @if == %R0 NIL {
            @break
        }

        LOAD %R0 @v0
        AND %R0 POINTER_MASK
        STORE @v0 [%R0 + CDR_OFFSET]
        LOAD %R0 [%R0]

        LOAD %R1 @v1
        AND %R1 POINTER_MASK
        STORE @v1 [%R1 + CDR_OFFSET]
        LOAD %R1 [%R1]

        CALL construct

        LOAD %R1 @v2
        CALL construct
        STORE @v2 %R0
    }
    LOAD %R0 @v2
}    
    

;;: evlis:
@fn evlis {
    @if == %R0 NIL {
        @epilogue
        RET
    }
    @allocate 2

    AND %R0 POINTER_MASK
    STORE @v0 %R0
    LOAD %R0 [%R0]
    CALL eval
    STORE @v1 %R0

    LOAD %R0 @v0
    LOAD %R0 [%R0 + CDR_OFFSET]
    CALL evlis

    MOV %R1 %R0
    LOAD %R0 @v1
    CALL construct
}



    
    
    
    

;;: write_str:
;;; %R0: char*
write_str:
    PUSH %R1
    @loop {
        LOAD.8 %R1 [%R0]
        INC %R0
        @when == TEST %R1 %R1 {
            @break
        }
        STORE.8 [buffer_cursor] %R1
        INC buffer_cursor
    }
    POP %R1
    RET

;;: write_number:
;;; %R0: int*
@fn write_number {
    @allocate 2
    PUSH %R0
    LOAD %R0 [%R0]
    STORE @v0 %SP
    @loop {
        STORE @v1 %R0
        REM @v1 10
        ADD @v1 '0'
        PUSH.8 @v1
        DIV %R0 10
        @when == TEST %R0 %R0 {
            @break
        }
    }
    @while != @v0 %SP {
        POP.8 [buffer_cursor]
        INC buffer_cursor
    }
    POP %R0
}
    
;;: emit:
emit:
    MOV buffer_cursor BUFFER_START
    PUSH %R0
    CALL emit_expr
    STORE.8 [buffer_cursor] '\n'
    INC buffer_cursor
    STORE.8 [buffer_cursor] 0
    INC buffer_cursor

    MOV %R0 BUFFER_START
    CALL eprint
    POP %R0
    RET
    

;;: emit_expr:
emit_expr:
    @if == %R0 NIL {
        MOV %R0 nil
        CALL write_str
        MOV %R0 NIL
        RET
    }

    PUSH %R0
    AND %R0 TYPE_MASK

    @if == %R0 NUMBER_TAG {
        LOAD %R0 [%SP]
        AND %R0 POINTER_MASK
        CALL write_number
        POP %R0
        RET
    }

    @if == %R0 SYMBOL_TAG {
        LOAD %R0 [%SP]
        AND %R0 POINTER_MASK
        CALL write_str
        POP %R0
        RET
    }


    @if == %R0 STRING_TAG {
        LOAD %R0 [%SP]
        STORE.8 [buffer_cursor] 34
        INC buffer_cursor
        AND %R0 POINTER_MASK
        CALL write_str
        STORE.8 [buffer_cursor] 34
        INC buffer_cursor
        POP %R0
        RET
    }

    @if == %R0 PRIMITIVE_TAG {
        MOV %R0 primitive
        CALL write_str
        POP %R0
        RET
    }

    @if == %R0 SPECIAL_TAG {
        MOV %R0 special
        CALL write_str
        POP %R0
        RET
    }

    @if == %R0 CLOSURE_TAG {
        MOV %R0 closure
        CALL write_str
        POP %R0
        RET
    }


    @if == %R0 CONS_TAG {
        STORE.8 [buffer_cursor] '('
        INC buffer_cursor

        LOAD %R0 [%SP]
        AND %R0 POINTER_MASK
        PUSH %R0
        LOAD %R0 [%R0]
        CALL emit_expr

        MOV %R0 dot
        CALL write_str
    
        POP %R0
        LOAD %R0 [%R0 + CDR_OFFSET]
        CALL emit_expr

        STORE.8 [buffer_cursor] ')'
        INC buffer_cursor
        POP %R0
        RET
    }

    MOV %R0 unimplemented
    MOV %R1 emit_expr
    POP %R2
    JMP exit1



;;: construct:
construct:
    STORE [ptr_heap_head] %R0
    STORE [ptr_heap_head + CDR_OFFSET] %R1
    
    MOV %R0 ptr_heap_head
    ADD %R0 CONS_TAG
    ADD ptr_heap_head 16
    
    RET

    
;;: parse_expr:
parse_expr:
    CALL bump
    LOAD.8 char [TOKEN_START]

    @if == char '(' {
        CALL parse_list
        RET
    }

    @if == char ')' {
        MOV %R0 err_unexpect_right_paren
        JMP exit1
    }

    CALL is_number
    @when != TEST %R0 %R0 {
        CALL parse_number
        RET
    }

    @if == char 34 {
        CALL parse_string
        RET
    }

    CALL parse_ident
    RET
    

;;: parse_ident:
parse_ident:
    PUSH value_heap_head

    MOV %R0 TOKEN_START
    @while != char 0 {
        LOAD.8 char [%R0]
        INC %R0
        STORE.8 [value_heap_head] char
        INC value_heap_head
    }
    CALL align

    POP %R0
    ADD %R0 SYMBOL_TAG
    RET
    

;;: parse_string:
parse_string:
    PUSH value_heap_head

    LEA %R0 [TOKEN_START + 1]
    @loop {
        LOAD.8 char [%R0]
        @if == char 34 {
            STORE.8 [value_heap_head] 0
            INC value_heap_head
            @break
        }

        @when == TEST char char {
            MOV %R0 err_unterminated_string_literal
            JMP exit1
        }
    
        INC %R0
        STORE.8 [value_heap_head] char
        INC value_heap_head
    }
    CALL align

    POP %R0
    ADD %R0 STRING_TAG
    RET
    
    
;;: parse_number:
parse_number:
    PUSH %R1
    MOV %R1 TOKEN_START
    MOV %R0 0
    @loop {
        LOAD.8 char [%R1]
        @when == TEST char char {
            @break
        }
        MUL %R0 10
        SUB char '0'
        ADD %R0 char
        INC %R1
    }

    CALL make_number
    POP %R1
    RET


;;: make_ptr:
make_ptr:
    STORE [value_heap_head] %R0
    MOV %R0 value_heap_head
    ADD value_heap_head NUMBER_SIZE
    RET


;;: make_number:
;;; %R0: number
make_number:
    STORE [value_heap_head] %R0
    MOV %R0 value_heap_head
    ADD value_heap_head NUMBER_SIZE
    ADD %R0 NUMBER_TAG
    RET


;;: make_primitive:
;;; %R0: func*
make_primitive:
    STORE [value_heap_head] %R0
    MOV %R0 value_heap_head
    ADD value_heap_head NUMBER_SIZE
    ADD %R0 PRIMITIVE_TAG
    RET


;;: make_special_form:
;;; %R0: func*
make_special_form:
    STORE [value_heap_head] %R0
    MOV %R0 value_heap_head
    ADD value_heap_head NUMBER_SIZE
    ADD %R0 SPECIAL_TAG
    RET

    
;;: make_symbol:
;;; %R0: char*
make_symbol:
    PUSH value_heap_head
    @while != [%R0] 0 {
        STORE.8 [value_heap_head] [%R0]
        INC value_heap_head
        INC %R0
    }
    STORE.8 [value_heap_head] 0
    INC value_heap_head

    CALL align
    POP %R0
    ADD %R0 SYMBOL_TAG
    RET
    

;;: make_closure:
make_closure:
    CALL make_with_env
    ADD %R0 CLOSURE_TAG
    RET
    

;;: make_macro:
make_macro:
    CALL make_with_env
    ADD %R0 MACRO_TAG
    RET


;;: make_with_env:
make_with_env:
    STORE [value_heap_head] %R0
    STORE [value_heap_head + 8] %R1
    STORE [value_heap_head + 16] %R2
    MOV %R0 value_heap_head
    ADD value_heap_head 24
    RET

    
;;: parse_list:
parse_list:
    CALL skip
    LOAD.8 char [read_cursor]

    @if == char ')' {
        INC read_cursor
        MOV %R0 NIL
        RET
    }

    CALL parse_expr
    PUSH %R0

    CALL parse_list
    MOV %R1 %R0
    POP %R0

    CALL construct
    RET


;;: lookup_value:
;;; %R0: char*
;;; %R1: cons*
@fn lookup_value {    
    @allocate 1
    STORE @v0 %R0
    MOV %R0 %R1

    @loop {
        @if == %R0 NIL {
            @break
        }

        AND %R0 POINTER_MASK
        PUSH %R0
        ;; ((key . value) . next)
        LOAD %R0 [%R0]
        ;; (key . value)

        PUSH %R0
        AND %R0 POINTER_MASK
        ;; key
        LOAD %R0 [%R0]
        ;; char*
        AND %R0 POINTER_MASK
        LOAD %R1 @v0
        CALL strcmp

        @when == TEST %R0 %R0 {
            POP %R0
            AND %R0 POINTER_MASK
            LOAD %R0 [%R0 + CDR_OFFSET]
            @break
        }

        POP %ZR
        POP %R0
        AND %R0 POINTER_MASK
        LOAD %R0 [%R0 + CDR_OFFSET]
    }
}

    








;;: main:
main:
    CALL init

    @while != [read_cursor] 0 {
        CALL parse_expr
        CALL emit
        CALL eval
        CALL emit
    }

    ;; MOV %R0 ENV_START
    ;; CALL emit

    HALT


;;: init:
init:
    MOV.i8 POINTER_MASK -8
    CALL expand_src_file
    CALL allocate_token_buffer
    CALL allocate_heap
    CALL setup_special_form
    CALL setup_environment
    RET
    
    
;;: define_special_form:
;;; %R0: char*
;;; %R1: addr
define_special_form:
    CALL make_symbol
    PUSH %R0
    MOV %R0 %R1
    CALL make_special_form
    MOV %R1 %R0
    POP %R0
    CALL construct

    MOV %R1 SPECIAL_ENV_START
    CALL construct
    MOV SPECIAL_ENV_START %R0

    RET


    
;;: setup_special_form:
setup_special_form:
    MOV SPECIAL_ENV_START NIL

    ;; --- if ---
    MOV %R0 if
    MOV %R1 builtin_if
    CALL define_special_form

    ;; --- cond ---
    MOV %R0 cond
    MOV %R1 builtin_cond
    CALL define_special_form
    
    ;; --- quote ---
    MOV %R0 quote
    MOV %R1 builtin_quote
    CALL define_special_form

    ;; --- lambda ---
    MOV %R0 lambda
    MOV %R1 builtin_lambda
    CALL define_special_form
    
    ;; --- define ---
    MOV %R0 define
    MOV %R1 builtin_define
    CALL define_special_form

    ;; --- macro ---
    MOV %R0 macro
    MOV %R1 builtin_macro
    CALL define_special_form
    
    RET


;;: define_primitive:
;;; %R0: char*
;;; %R1: addr
define_primitive:
    CALL make_symbol
    PUSH %R0
    MOV %R0 %R1
    CALL make_primitive
    MOV %R1 %R0
    POP %R0
    CALL construct

    MOV %R1 ENV_START
    CALL construct
    MOV ENV_START %R0

    RET

    
;;: setup_environment:
setup_environment:
    MOV ENV_START NIL

    ;; --- NIL ---
    MOV %R0 nil
    CALL make_symbol
    MOV %R1 NIL
    CALL construct
    MOV %R1 ENV_START
    CALL construct
    MOV ENV_START %R0

    ;; --- T ---
    MOV %R0 t
    CALL make_symbol
    MOV %R1 %R0
    MOV GLOVAL_T %R0
    CALL construct
    MOV %R1 ENV_START
    CALL construct
    MOV ENV_START %R0

    ;; --- exit ---
    MOV %R0 exit
    MOV %R1 exit0
    CALL define_primitive

    ;; --- atom ---
    MOV %R0 atom
    MOV %R1 builtin_atom
    CALL define_primitive

    ;; --- eq ---
    MOV %R0 eq
    MOV %R1 builtin_eq
    CALL define_primitive

    ;; --- car ---
    MOV %R0 car
    MOV %R1 builtin_car
    CALL define_primitive

    ;; --- cdr ---
    MOV %R0 cdr
    MOV %R1 builtin_cdr
    CALL define_primitive

    ;; --- cons ---
    MOV %R0 cons
    MOV %R1 builtin_cons
    CALL define_primitive

    ;; --- add ---
    MOV %R0 add
    MOV %R1 builtin_add
    CALL define_primitive

    ;; --- mul ---
    MOV %R0 mul
    MOV %R1 builtin_mul
    CALL define_primitive

    ;; --- sub ---
    MOV %R0 sub
    MOV %R1 builtin_sub
    CALL define_primitive

    ;; --- div ---
    MOV %R0 div
    MOV %R1 builtin_div
    CALL define_primitive



    RET    


    
;;: allocate_token_buffer:
allocate_token_buffer:
    MOV %R0 SYS_SBRK
    MOV %R1 TOKEN_SIZE
    SYSCALL
    MOV TOKEN_START %R0
    RET

    
;;: allocate_heap:
allocate_heap:
    MOV %R0 SYS_MMAP
    MOV %R1 BUFFER_SIZE
    SYSCALL
    MOV BUFFER_START %R0
    
    MOV %R0 SYS_MMAP
    MOV %R1 HEAP_SIZE
    SYSCALL
    MOV VALUE_HEAP_START %R0
    MOV value_heap_head VALUE_HEAP_START
    
    MOV %R0 SYS_MMAP
    SYSCALL
    MOV PTR_HEAP_START %R0
    MOV ptr_heap_head PTR_HEAP_START
    RET

    
;;: expand_src_file:
expand_src_file:
    LOAD %R0 @v0
    @if != %R0 2 {
        MOV %R0 err_expect_filename
        JMP exit1
    }

    MOV %R0 SYS_MMAP
    MOV %R1 SRC_SIZE
    SYSCALL
    MOV read_cursor %R0

    LOAD %R0 @v1
    CALL strlen
    MOV %R2 %R0

    MOV %R0 SYS_OPEN
    LOAD %R1 @v1
    MOV %R3 O_READ_ONLY
    SYSCALL

    @when == CMP.i8 %R0 -1 {
        MOV %R0 err_cannot_open_file
        JMP exit1
    }

    MOV %R1 %R0
    MOV %R0 SYS_READ
    MOV %R2 read_cursor
    MOV %R3 SRC_SIZE
    SYSCALL

    MOV %R0 SYS_CLOSE
    SYSCALL
    
    RET

    
;;: is_number:
is_number:
    MOV %R0 TOKEN_START
    @loop {
        LOAD.8 char [%R0]
        INC %R0
        @when == TEST char char {
            MOV %R0 1
            RET
        }
        @if < char '0' {
            @break
        }
        @if > char '9' {
            @break
        }
    }
    MOV %R0 0
    RET
    

;;: bump:
bump:
    CALL skip
    MOV token_size 0
     @loop {
        LOAD.8 char [read_cursor]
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
        @if == char '(' {
            @when == TEST token_size token_size {
                STORE.8 [TOKEN_START] char
                INC token_size
                INC read_cursor
            }
            @break
        }
        @if == char ')' {
            @when == TEST token_size token_size {
                STORE.8 [TOKEN_START] char
                INC token_size
                INC read_cursor
            }
            @break
        }
        STORE.8 [TOKEN_START + token_size] char
        INC token_size
        INC read_cursor
    }
    STORE.8 [TOKEN_START + token_size] 0
    RET

    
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

    
align:
    ADD value_heap_head 7
    AND value_heap_head POINTER_MASK
    RET

;;: exit1:
;;; %R0: char* msg
exit1:
    CALL eprint
    MOV %R0 1
    HALT


exit0:
    MOV %R0 0
    HALT


    
;;: === PRIMITIVE_SECTION === :;;



;;: builtin_atom:
;;; %R0: cons*
builtin_atom:
    AND %R0 POINTER_MASK
    LOAD %R0 [%R0]
    AND %R0 TYPE_MASK
    @if != %R0 CONS_TAG {
        MOV %R0 GLOVAL_T
    }else{
        MOV %R0 NIL
    }
    RET

    
;;: builtin_eq:
builtin_eq:
    AND %R0 POINTER_MASK
    MOV %R1 %R0
    LOAD %R0 [%R0]
    LOAD %R1 [%R1 + CDR_OFFSET]
    AND %R1 POINTER_MASK
    LOAD %R1 [%R1]

    @if == %R0 %R1 {
        MOV %R0 GLOVAL_T
        RET
    }

    @prologue
    @allocate 2
    STORE @v0 %R0
    STORE @v1 %R1
    AND %R0 TYPE_MASK
    AND %R1 TYPE_MASK
    @if == %R0 NUMBER_TAG {
        @if == %R1 NUMBER_TAG {
            LOAD %R0 @v0
            AND %R0 POINTER_MASK
            LOAD %R0 [%R0]
            LOAD %R1 @v1
            AND %R1 POINTER_MASK
            LOAD %R1 [%R1]
            @if == %R0 %R1 {
                MOV %R0 GLOVAL_T
                @epilogue
                RET
            }
        }
    }
    MOV %R0 NIL
    @epilogue
    RET
    
    
;;: builtin_car:
;;; %R0: cons*
builtin_car:
    PUSH %R1
    AND %R0 POINTER_MASK
    LOAD %R0 [%R0]
    MOV %R1 %R0
    AND %R1 TYPE_MASK
    @if != %R1 CONS_TAG {
        MOV %R1 %R0
        MOV %R0 err_expect_conscell
        JMP exit1
    }
    AND %R0 POINTER_MASK
    LOAD %R0 [%R0]
    POP %R1
    RET


;;: builtin_cdr:
;;; %R0: cons*
builtin_cdr:
    PUSH %R1
    AND %R0 POINTER_MASK
    LOAD %R0 [%R0]
    MOV %R1 %R0
    AND %R1 TYPE_MASK
    @if != %R1 CONS_TAG {
        MOV %R1 %R0
        MOV %R0 err_expect_conscell
        JMP exit1
    }
    AND %R0 POINTER_MASK
    LOAD %R0 [%R0 + CDR_OFFSET]
    POP %R1
    RET


;;: builtin_cons:
;;; %R0: cons*
builtin_cons:   
    PUSH %R1 
    AND %R0 POINTER_MASK
    MOV %R1 %R0
    LOAD %R0 [%R0]
    LOAD %R1 [%R1 + CDR_OFFSET]
    CALL construct
    POP %R1
    RET
    

;;: init_arithmetic_op:
init_arithmetic_op:
    @if == %R0 NIL {
        MOV %R0 err_expect_at_least_2_args
        MOV %R1 init_arithmetic_op
        JMP exit1
    }

    STORE @v1 %R0
    AND %R0 POINTER_MASK
    LOAD %R0 [%R0]

    PUSH %R0
    AND %R0 TYPE_MASK
    @if != %R0 NUMBER_TAG {
        MOV %R0 err_expect_number
        MOV %R1 builtin_add
        JMP exit1
    }
    POP %R0
    AND %R0 POINTER_MASK
    LOAD @v0 [%R0]

    LOAD %R0 @v1
    AND %R0 POINTER_MASK
    LOAD %R0 [%R0 + CDR_OFFSET]
    
    RET

    
    
;;: builtin_add:
;;; %R0: cons*
builtin_add:
    @prologue
    @allocate 2
    ;; CALL init_arithmetic_op
    STORE @v0 0
    @loop {
        @if == %R0 NIL {
            @break
        }
        STORE @v1 %R0
        AND %R0 POINTER_MASK
        LOAD %R0 [%R0]

        PUSH %R0
        AND %R0 TYPE_MASK
        @if != %R0 NUMBER_TAG {
            MOV %R0 err_expect_number
            MOV %R1 builtin_add
            JMP exit1
        }
        POP %R0
        AND %R0 POINTER_MASK
        ADD @v0 [%R0]

        LOAD %R0 @v1
        AND %R0 POINTER_MASK
        LOAD %R0 [%R0 + CDR_OFFSET]
    }
    LOAD %R0 @v0
    CALL make_number
    @epilogue
    RET

    
;;: builtin_mul:
;;; %R0: cons*
builtin_mul:
    @prologue
    @allocate 2
    CALL init_arithmetic_op
    @loop {
        @if == %R0 NIL {
            @break
        }
        STORE @v1 %R0
        AND %R0 POINTER_MASK
        LOAD %R0 [%R0]

        PUSH %R0
        AND %R0 TYPE_MASK
        @if != %R0 NUMBER_TAG {
            MOV %R0 err_expect_number
            MOV %R1 builtin_add
            JMP exit1
        }
        POP %R0
        AND %R0 POINTER_MASK
        MUL @v0 [%R0]

        LOAD %R0 @v1
        AND %R0 POINTER_MASK
        LOAD %R0 [%R0 + CDR_OFFSET]
    }
    LOAD %R0 @v0
    CALL make_number
    @epilogue
    RET


;;: builtin_sub:
;;; %R0: cons*
builtin_sub:
    @prologue
    @allocate 2
    CALL init_arithmetic_op
    @if != %R0 NUMBER_TAG {
        MOV %R0 err_expect_number
        MOV %R1 builtin_add
        JMP exit1
    }
    POP %R0
    AND %R0 POINTER_MASK
    LOAD @v0 [%R0]

    
    POP %R0
    LOAD %R0 [%R0 + CDR_OFFSET]
    
    @loop {
        @if == %R0 NIL {
            @break
        }
        STORE @v1 %R0
        AND %R0 POINTER_MASK
        LOAD %R0 [%R0]

        PUSH %R0
        AND %R0 TYPE_MASK
        @if != %R0 NUMBER_TAG {
            MOV %R0 err_expect_number
            MOV %R1 builtin_add
            JMP exit1
        }
        POP %R0
        AND %R0 POINTER_MASK
        SUB @v0 [%R0]

        LOAD %R0 @v1
        AND %R0 POINTER_MASK
        LOAD %R0 [%R0 + CDR_OFFSET]
    }
    LOAD %R0 @v0
    CALL make_number
    @epilogue
    RET

    
;;: builtin_div:
;;; %R0: cons*
builtin_div:
    @prologue
    @allocate 2
    CALL init_arithmetic_op
    @loop {
        @if == %R0 NIL {
            @break
        }
        STORE @v1 %R0
        AND %R0 POINTER_MASK
        LOAD %R0 [%R0]

        PUSH %R0
        AND %R0 TYPE_MASK
        @if != %R0 NUMBER_TAG {
            MOV %R0 err_expect_number
            MOV %R1 builtin_add
            JMP exit1
        }
        POP %R0
        AND %R0 POINTER_MASK
        DIV @v0 [%R0]

        LOAD %R0 @v1
        AND %R0 POINTER_MASK
        LOAD %R0 [%R0 + CDR_OFFSET]
    }
    LOAD %R0 @v0
    CALL make_number
    @epilogue
    RET




;;: === SPECIAL_SECTION === :;;



;;: builtin_if:
;;; %R0: cons*
builtin_if:
    AND %R0 POINTER_MASK
    PUSH %R0
    LOAD %R0 [%R0]
    CALL eval
    MOV %R1 %R0

    POP %R0
    LOAD %R0 [%R0 + CDR_OFFSET]
    AND %R0 POINTER_MASK
    @if != %R1 NIL {
        LOAD %R0 [%R0]
        CALL eval
    }else{
        LOAD %R0 [%R0 + CDR_OFFSET]
        AND %R0 POINTER_MASK
        LOAD %R0 [%R0]
        CALL eval
    }
    RET
    


;;: builtin_cond:
;;; %R0: cons*
builtin_cond:
    @prologue
    @allocate 1
    STORE @v0 %R0

    @loop {
        LOAD %R0 @v0
        @if == %R0 NIL {
            @break
        }

        AND %R0 POINTER_MASK
        LOAD %R1 [%R0]
        STORE @v0 [%R0 + CDR_OFFSET]

        PUSH %R1
        AND %R1 POINTER_MASK
        LOAD %R0 [%R1]
        CALL eval

        @if == %R0 GLOVAL_T {
            POP %R1
            AND %R1 POINTER_MASK
            LOAD %R0 [%R1 + CDR_OFFSET]

            AND %R0 POINTER_MASK
            LOAD %R0 [%R0]
            CALL eval
            @break
        }
        POP %R1
    }
    @epilogue
    RET

;;: builtin_quote:
;;; %R0: cons*
builtin_quote:
    AND %R0 POINTER_MASK
    LOAD %R0 [%R0]
    RET


;;: builtin_lambda:
builtin_lambda:
    MOV %R2 %R0
    AND %R2 POINTER_MASK
    LOAD %R0 [%R2]
    LOAD %R1 [%R2 + CDR_OFFSET]
    MOV %R2 ENV_START
    CALL make_closure
    RET


;;: builtin_macro:
builtin_macro:
    MOV %R2 %R0
    AND %R2 POINTER_MASK
    LOAD %R0 [%R2]
    LOAD %R1 [%R2 + CDR_OFFSET]
    MOV %R2 ENV_START
    CALL make_macro
    RET

    
    
;;: builtin_define:
;;; %R0: cons*
builtin_define:
    AND %R0 POINTER_MASK
    MOV %R1 %R0
    ;; %R1: (key . (value . NIL))
    LOAD %R0 [%R0]
    PUSH %R0
    ;; %R0: key
    AND %R0 TYPE_MASK
    @if != %R0 SYMBOL_TAG {
        MOV %R0 err_expect_symbol
        MOV %R1 builtin_define
        JMP exit1
    }
    LOAD %R0 [%R1 + CDR_OFFSET]
    ;; %R0: (value . NIL)
    AND %R0 POINTER_MASK
    LOAD %R0 [%R0]
    ;; %R0: value
    CALL eval
    MOV %R1 %R0
    POP %R0
    PUSH %R1
    CALL construct

    MOV %R1 ENV_START
    CALL construct
    MOV ENV_START %R0
    POP %R0
    RET
    
    
