main:
    HALT


f1:
    MOV %R0 0
    @while == %R0 0 {
        MOV %R0 1
    }

    
    @when == TEST %R0 %R0 {
        MOV %R0 1
    }
    @loop {
        @when == TEST %R0 %R0 {
            @break
        }
        @if != %R0 '{' {
            @continue
        }
    }
    RET

@fn f2 {
    MOV %R0 0
}
