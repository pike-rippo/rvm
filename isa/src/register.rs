use crate::{ByteCodec, Error};

pub const REGISTER_SIZE: usize = 32;

pub const GENERAL_REG: u8 = 0b0000_0000;
pub const SPECIAL_REG: u8 = 0b1000_0000;

const ID_MASK: u8 = 0b0111_1111;
pub const ZR: u8 = 0x00;
pub const PC: u8 = 0x01;
pub const SP: u8 = 0x02;
pub const FP: u8 = 0x03;

#[derive(Debug, Clone, PartialEq)]
pub struct Register {
    value: u8,
}

impl Register {
    #[inline]
    pub const SIZE: usize = 1;

    #[inline]
    pub const fn size(&self) -> usize {
        1
    }

    #[inline]
    pub fn new(value: u8) -> Self {
        Self { value }
    }

    #[inline]
    pub fn is_special(&self) -> bool {
        self.value & SPECIAL_REG != 0
    }

    #[inline]
    pub fn id(&self) -> u8 {
        self.value & ID_MASK
    }
}

impl ByteCodec for Register {
    type Error = Error;

    fn from_bytes(index: &mut usize, buf: &[u8]) -> Result<Self, Self::Error> {
        let value = u8::from_bytes(index, buf)?;
        let special = value & SPECIAL_REG != 0;
        let id = value & ID_MASK;

        if special {
            check_special_id(id)?;
        } else {
            check_general_id(id)?;
        }

        Ok(Self::new(value))
    }

    fn write_bytes(&self, buf: &mut Vec<u8>) {
        let value = (self.is_special() as u8) << 7 | self.id();
        buf.push(value);
    }
}

fn check_general_id(id: u8) -> Result<u8, Error> {
    if id < REGISTER_SIZE as u8 {
        Ok(id)
    } else {
        Err(Error::InvalidRegisterId(id))
    }
}

fn check_special_id(id: u8) -> Result<u8, Error> {
    if id <= FP {
        Ok(id)
    } else {
        Err(Error::InvalidRegisterId(id))
    }
}
