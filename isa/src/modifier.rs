use crate::{ByteCodec, Error};

mod signed {
    pub const MASK: u8 = 0b1;
    pub const UNSIGNED: u8 = 0b0;
    pub const SIGNED: u8 = 0b1;
}

mod width {
    pub const MASK: u8 = 0b110;
    pub const BYTE: u8 = 0b000;
    pub const WORD: u8 = 0b010;
    pub const DWORD: u8 = 0b100;
    pub const QWORD: u8 = 0b110;
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Signed {
    Unsigned,
    Signed,
}

impl Default for Signed {
    fn default() -> Self {
        Self::Unsigned
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Width {
    Byte,
    Word,
    DWord,
    QWord,
}

impl Default for Width {
    fn default() -> Self {
        Self::QWord
    }
}

impl Width {
    pub fn bits(&self) -> u64 {
        match self {
            Width::Byte => 8,
            Width::Word => 16,
            Width::DWord => 32,
            Width::QWord => 64,
        }
    }

    pub fn bytes(&self) -> u64 {
        match self {
            Width::Byte => 1,
            Width::Word => 2,
            Width::DWord => 4,
            Width::QWord => 8,
        }
    }

    pub fn mask(&self) -> u64 {
        if *self == Self::QWord {
            !0
        } else {
            (1 << self.bits()) - 1
        }
    }
}

#[derive(Debug, Default, Clone, Copy, PartialEq, Eq)]
pub struct Modifier {
    pub signed: Signed,
    pub width: Width,
}

impl From<u8> for Modifier {
    fn from(value: u8) -> Self {
        let width = match value & width::MASK {
            width::BYTE => Width::Byte,
            width::WORD => Width::Word,
            width::DWORD => Width::DWord,
            width::QWORD => Width::QWord,
            _ => unreachable!("Invalid width"),
        };
        let sign = match value & signed::MASK {
            signed::UNSIGNED => Signed::Unsigned,
            signed::SIGNED => Signed::Signed,
            _ => unreachable!("Invalid sign"),
        };
        Self {
            signed: sign,
            width,
        }
    }
}

impl Into<u8> for Modifier {
    fn into(self) -> u8 {
        let r = match self.width {
            Width::Byte => width::BYTE,
            Width::Word => width::WORD,
            Width::DWord => width::DWORD,
            Width::QWord => width::QWORD,
        };
        r | match self.signed {
            Signed::Unsigned => signed::UNSIGNED,
            Signed::Signed => signed::SIGNED,
        }
    }
}

impl Modifier {
    pub const SIZE: usize = 1;

    pub const fn size(&self) -> usize {
        1
    }

    pub fn new(signed: Signed, width: Width) -> Self {
        Self { signed, width }
    }

    pub fn extend(&self, value: u64) -> u64 {
        match self.signed {
            Signed::Unsigned => value & self.width.mask(),
            Signed::Signed => {
                let shift = 64 - self.width.bits();
                ((value << shift) as i64 >> shift) as u64
            }
        }
    }
}

impl ByteCodec for Modifier {
    type Error = Error;

    fn from_bytes(index: &mut usize, buf: &[u8]) -> Result<Self, Self::Error> {
        let byte = u8::from_bytes(index, buf)?;
        let width = match byte & width::MASK {
            width::BYTE => Width::Byte,
            width::WORD => Width::Word,
            width::DWORD => Width::DWord,
            width::QWORD => Width::QWord,
            _ => unreachable!("Invalid width"),
        };
        let sign = match byte & signed::MASK {
            signed::UNSIGNED => Signed::Unsigned,
            signed::SIGNED => Signed::Signed,
            _ => unreachable!("Invalid sign"),
        };
        Ok(Self {
            width,
            signed: sign,
        })
    }

    fn write_bytes(&self, buf: &mut Vec<u8>) {
        let t = match self.width {
            Width::Byte => width::BYTE,
            Width::Word => width::WORD,
            Width::DWord => width::DWORD,
            Width::QWord => width::QWORD,
        };
        let v = t | match self.signed {
            Signed::Unsigned => signed::UNSIGNED,
            Signed::Signed => signed::SIGNED,
        };
        buf.push(v);
    }
}

pub enum ValueKind {
    U8,
    I8,
    U16,
    I16,
    U32,
    I32,
    U64,
    I64,
}

impl From<Modifier> for ValueKind {
    fn from(value: Modifier) -> Self {
        match (value.signed, value.width) {
            (Signed::Unsigned, Width::Byte) => ValueKind::U8,
            (Signed::Unsigned, Width::Word) => ValueKind::U16,
            (Signed::Unsigned, Width::DWord) => ValueKind::U32,
            (Signed::Unsigned, Width::QWord) => ValueKind::U64,
            (Signed::Signed, Width::Byte) => ValueKind::I8,
            (Signed::Signed, Width::Word) => ValueKind::I16,
            (Signed::Signed, Width::DWord) => ValueKind::I32,
            (Signed::Signed, Width::QWord) => ValueKind::I64,
        }
    }
}

impl Into<Modifier> for ValueKind {
    fn into(self) -> Modifier {
        match self {
            ValueKind::U8 => Modifier {
                signed: Signed::Unsigned,
                width: Width::Byte,
            },
            ValueKind::I8 => Modifier {
                signed: Signed::Signed,
                width: Width::Byte,
            },
            ValueKind::U16 => Modifier {
                signed: Signed::Unsigned,
                width: Width::Word,
            },
            ValueKind::I16 => Modifier {
                signed: Signed::Signed,
                width: Width::Word,
            },
            ValueKind::U32 => Modifier {
                signed: Signed::Unsigned,
                width: Width::DWord,
            },
            ValueKind::I32 => Modifier {
                signed: Signed::Signed,
                width: Width::DWord,
            },
            ValueKind::U64 => Modifier {
                signed: Signed::Unsigned,
                width: Width::QWord,
            },
            ValueKind::I64 => Modifier {
                signed: Signed::Signed,
                width: Width::QWord,
            },
        }
    }
}
