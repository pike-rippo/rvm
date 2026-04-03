@define {
    cursor %R10
}

src:    
@embed64 {
    lit 10
    lit 30
    add
    lit 2
    add
    exit
}
    
;;: main:
main:
    MOV cursor src
next:  
    ADD cursor 8
    LOAD %PC [cursor - 8]

;;: lit:
lit:
    PUSH [cursor]
    ADD cursor 8
    JMP next
    
;;: add:
add:
    POP %R0
    POP %R1
    ADD %R0 %R1
    PUSH %R0
    JMP next
    
;;: dup:
dup:
    PUSH [%SP]
    JMP next

;;: swap:
swap:
    POP %R0
    POP %R1
    PUSH %R0
    PUSH %R1
    JMP next

;;: drop:
drop:
    POP %R0
    JMP next
   
;;: exit:
exit:
    POP %R0
    HALT
    
