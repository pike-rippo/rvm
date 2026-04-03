use crate::{ByteCodec, Error, modifier::Modifier, operand::Operand};

#[derive(Debug, Default)]
pub struct InstructionBuilder {
    opcode: u8,
    m: Option<Modifier>,
    o1: Option<Operand>,
    o2: Option<Operand>,
}

impl InstructionBuilder {
    pub fn new() -> Self {
        Self::default()
    }

    pub fn opcode(&mut self, opcode: u8) -> &mut Self {
        self.opcode = opcode;
        self
    }

    pub fn modifier(&mut self, modifier: Option<Modifier>) -> &mut Self {
        self.m = modifier;
        self
    }

    pub fn operand1(&mut self, operand: Operand) -> &mut Self {
        self.o1 = Some(operand);
        self
    }

    pub fn operand2(&mut self, operand: Operand) -> &mut Self {
        self.o2 = Some(operand);
        self
    }
}

macro_rules! define_instruction {
    (
        $(
            $name:ident ; $upper_name: ident : $opcode:expr ; [$($alias:literal),*] => ($($arg_name:ident : $arg_ty:ty),*)
        ),* $(,)?
    ) => {
        pub mod opcode {
            pub const SIZE: usize = 1;
            pub const JMP_START: u8 = 0x30;
            pub const JMP_END: u8 = 0x40;
            $(pub const $upper_name: u8 = $opcode;)*
        }

        #[derive(Debug)]
        pub enum Instruction {
            $($name($($arg_ty),*)),*
        }

        impl Instruction {
            pub fn size(&self) -> usize {
                match self {
                    $(
                        Self::$name($($arg_name),*) => {
                            opcode::SIZE
                            $(
                                + $arg_name.size()
                            )*
                        }
                    )*
                }
            }

            pub fn parse_opcode(s: &str) -> Option<u8> {
                match s {
                    $(
                        $($alias)|* => Some(opcode::$upper_name),
                    )*
                    _ => None
                }
            }
        }

        impl ByteCodec for Instruction {
            type Error = Error;

            fn from_bytes(index: &mut usize, buf: &[u8]) -> Result<Self, Self::Error> {
                let op = u8::from_bytes(index, buf)?;

                match op {
                    $(
                        opcode::$upper_name => {
                            Ok(Self::$name(
                                $( <$arg_ty as ByteCodec>::from_bytes(index, buf)? ),*
                            ))
                        }
                    )*
                    _ => Err(Error::InvalidOpcode(op)),
                }
            }

            fn write_bytes(&self, buf: &mut Vec<u8>) {
                match self {
                    $(
                        Self::$name($($arg_name),*) => {
                            buf.push(opcode::$upper_name);
                            $($arg_name.write_bytes(buf);)*
                        }
                    )*
                }
            }
        }

        impl InstructionBuilder {
            pub fn build(&mut self) -> Option<Instruction> {
                match self.opcode {
                    $(
                        opcode::$upper_name => {
                            Some(Instruction::$name(
                                $( self.$arg_name.take()? ),*
                            ))
                        }
                    )*
                    _ => None,
                }
            }
        }
    };
}

define_instruction! {
    Mov; MOV: 0x01; ["MOV"] => (m: Modifier, o1: Operand, o2: Operand),
    Adr; ADR: 0x02; ["ADR"] => (m: Modifier, o1: Operand, o2: Operand),
    Lea; LEA: 0x03; ["LEA"] => (m: Modifier, o1: Operand, o2: Operand),
    Store; STORE: 0x04; ["STORE", "ST"] => (m: Modifier, o1: Operand, o2: Operand),
    Load; LOAD: 0x05; ["LOAD", "LD"] => (m: Modifier, o1: Operand, o2: Operand),
    Push; PUSH: 0x06; ["PUSH"] => (m: Modifier, o1: Operand),
    Pop; POP: 0x07; ["POP"] => (m: Modifier, o1: Operand),

    Add; ADD: 0x10; ["ADD"] => (m: Modifier, o1: Operand, o2: Operand),
    Sub; SUB: 0x11; ["SUB"] => (m: Modifier, o1: Operand, o2: Operand),
    Mul; MUL: 0x12; ["MUL"] => (m: Modifier, o1: Operand, o2: Operand),
    Div; DIV: 0x13; ["DIV"] => (m: Modifier, o1: Operand, o2: Operand),
    Rem; REM: 0x14; ["REM"] => (m: Modifier, o1: Operand, o2: Operand),
    Shl; SHL: 0x15; ["SHL"] => (m: Modifier, o1: Operand, o2: Operand),
    Shr; SHR: 0x16; ["SHR"] => (m: Modifier, o1: Operand, o2: Operand),
    Cmp; CMP: 0x17; ["CMP"] => (m: Modifier, o1: Operand, o2: Operand),
    Test; TEST: 0x18; ["TEST"] => (m: Modifier, o1: Operand, o2: Operand),
    Inc; INC: 0x19; ["INC"] => (m: Modifier, o1: Operand),
    Dec; DEC: 0x1A; ["DEC"] => (m: Modifier, o1: Operand),

    And; AND: 0x20; ["AND"] => (m: Modifier, o1: Operand, o2: Operand),
    Or; OR: 0x21; ["OR"] => (m: Modifier, o1: Operand, o2: Operand),
    Xor; XOR: 0x22; ["XOR"] => (m: Modifier, o1: Operand, o2: Operand),
    Neg; NEG: 0x23; ["NEG"] => (m: Modifier, o1: Operand),
    Not; NOT: 0x24; ["NOT"] => (m: Modifier, o1: Operand),

    Jmp; JMP: 0x30; ["JMP"] => (m: Modifier, o1: Operand),
    Jez; JEZ: 0x31; ["JEZ"] => (m: Modifier, o1: Operand),
    Jnz; JNZ: 0x32; ["JNZ"] => (m: Modifier, o1: Operand),
    Jgz; JGZ: 0x33; ["JGZ"] => (m: Modifier, o1: Operand),
    Jgez; JGEZ: 0x34; ["JGEZ"] => (m: Modifier, o1: Operand),
    Jlz; JLZ: 0x35; ["JLZ"] => (m: Modifier, o1: Operand),
    Jlez; JLEZ: 0x36; ["JLEZ"] => (m: Modifier, o1: Operand),
    Js; JS: 0x37; ["JS"] => (m: Modifier, o1: Operand),
    Jns; JNS: 0x38; ["JNS"] => (m: Modifier, o1: Operand),

    Call; CALL: 0x40; ["CALL"] => (o1: Operand),
    Ret; RET: 0x41; ["RET"] => (),

    Nop; NOP: 0xCC; ["NOP"] => (),

    Syscall; SYSCALL: 0xF0; ["SYSCALL"] => (),
    Halt; HALT: 0xFF; ["HALT"] => (),
}
