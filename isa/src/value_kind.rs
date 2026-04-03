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

impl ValueKind {
    pub fn new(byte: u8) -> Self {
        Self::from(byte)
    }

    pub fn new_with_extend(byte: u8) -> (Self, bool) {
        let sign_extended = (byte & 0b1000) != 0;

        (Self::from(byte), sign_extended)
    }

    pub fn to_u8(self, extended: bool) -> u8 {
        let (width, signed) = match self {
            Self::U8 => (0b00, 0b000),
            Self::I8 => (0b00, 0b100),
            Self::U16 => (0b01, 0b000),
            Self::I16 => (0b01, 0b100),
            Self::U32 => (0b10, 0b000),
            Self::I32 => (0b10, 0b100),
            Self::U64 => (0b11, 0b000),
            Self::I64 => (0b11, 0b100),
        };
        let extended: u8 = if extended { 0b1000 } else { 0b000 };

        width + signed + extended
    }
}

impl From<u8> for ValueKind {
    fn from(value: u8) -> Self {
        let with = value & 0b11;
        let signed = (value & 0b100) != 0;

        match (with, signed) {
            (0b00, false) => Self::U8,
            (0b00, true) => Self::I8,
            (0b01, false) => Self::U16,
            (0b01, true) => Self::I16,
            (0b10, false) => Self::U32,
            (0b10, true) => Self::I32,
            (0b11, false) => Self::U64,
            (0b11, true) => Self::I64,
            _ => unreachable!(),
        }
    }
}
