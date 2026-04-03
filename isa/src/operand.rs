use crate::{
    ByteCodec, Error,
    register::Register,
    types::{Addr, Imm, OFFSET_SIZE, Offset, WORD_SIZE},
};

pub mod tag {
    pub const SIZE: usize = 1;
    /// % ...
    pub const REG: u8 = 0x00;
    /// \[42\]
    pub const ABS_MEM: u8 = 0x01;
    /// \[%SP\]
    pub const REG_IND: u8 = 0x02;
    /// \[%FP + 8\]
    pub const REG_REL: u8 = 0x03;
    /// \[Base + Index*Scale\]
    pub const SIPB: u8 = 0x04;
    /// \[Base - Index*Scale\]
    pub const SIMB: u8 = 0x05;
    /// \[Base + Index*Scale +/- Displacement\]
    pub const DSIPB: u8 = 0x06;
    /// \[Base - Index*Scale +/- Displacement\]
    pub const DSIMB: u8 = 0x07;

    pub const IMM8: u8 = 0x11;
    pub const IMM16: u8 = 0x12;
    pub const IMM32: u8 = 0x13;
    pub const IMM64: u8 = 0x14;
}

#[derive(Debug, Clone)]
pub enum Operand {
    Reg(Register),
    AbsMem(Addr),
    RegInd(Register),
    RegRel(Register, Offset),
    Sipb(Register, Register, u8),
    Simb(Register, Register, u8),
    Dsipb(Register, Register, u8, Offset),
    Dsimb(Register, Register, u8, Offset),
    Imm8(u8),
    Imm16(u16),
    Imm32(u32),
    Imm64(u64),
}

impl Operand {
    #[inline]
    pub fn size(&self) -> usize {
        tag::SIZE
            + match self {
                Self::Reg(_) => Register::SIZE,
                Self::AbsMem(_) => WORD_SIZE as usize,
                Self::RegInd(_) => Register::SIZE,
                Self::RegRel(_, _) => Register::SIZE + OFFSET_SIZE as usize,
                Self::Sipb(_, _, _) | Self::Simb(_, _, _) => Register::SIZE * 2 + 1,
                Self::Dsipb(_, _, _, _) | Self::Dsimb(_, _, _, _) => {
                    Register::SIZE * 2 + 1 + OFFSET_SIZE as usize
                }
                Self::Imm8(_) => 1,
                Self::Imm16(_) => 2,
                Self::Imm32(_) => 4,
                Self::Imm64(_) => 8,
            }
    }

    pub fn check_writable(self) -> Option<Self> {
        match self {
            Self::Imm8(_) | Self::Imm16(_) | Self::Imm32(_) | Self::Imm64(_) => None,
            _ => Some(self),
        }
    }

    pub fn check_reg(self) -> Option<Self> {
        match self {
            reg @ Self::Reg(_) => Some(reg),
            _ => None,
        }
    }

    pub fn check_mem(self) -> Option<Self> {
        match self {
            abs @ Self::AbsMem(_) => Some(abs),
            ind @ Self::RegInd(_) => Some(ind),
            rel @ Self::RegRel(_, _) => Some(rel),
            sipb @ Self::Sipb(_, _, _) => Some(sipb),
            simb @ Self::Simb(_, _, _) => Some(simb),
            dsipb @ Self::Dsipb(_, _, _, _) => Some(dsipb),
            dsimb @ Self::Dsimb(_, _, _, _) => Some(dsimb),
            _ => None,
        }
    }
}

impl From<i64> for Operand {
    fn from(value: i64) -> Self {
        if i8::MIN as i64 <= value && value <= i8::MAX as i64 {
            Operand::Imm8(value as u8)
        } else if i16::MIN as i64 <= value && value <= i16::MAX as i64 {
            Operand::Imm16(value as u16)
        } else if i32::MIN as i64 <= value && value <= i32::MAX as i64 {
            Operand::Imm32(value as u32)
        } else {
            Operand::Imm64(value as u64)
        }
    }
}

impl ByteCodec for Operand {
    type Error = Error;

    fn from_bytes(index: &mut usize, buf: &[u8]) -> Result<Self, Self::Error> {
        let tag = *buf.get(*index).ok_or(Error::EndOfBuffer)?;
        *index += 1;

        match tag {
            tag::REG => {
                let reg = Register::from_bytes(index, buf)?;
                Ok(Operand::Reg(reg))
            }
            tag::ABS_MEM => {
                let addr = Addr::from_bytes(index, buf)?;
                Ok(Operand::AbsMem(addr))
            }
            tag::REG_IND => {
                let reg = Register::from_bytes(index, buf)?;
                Ok(Operand::RegInd(reg))
            }
            tag::REG_REL => {
                let reg = Register::from_bytes(index, buf)?;
                let offset = Offset::from_bytes(index, buf)?;
                Ok(Operand::RegRel(reg, offset))
            }
            tag::SIPB => {
                let base = Register::from_bytes(index, buf)?;
                let idx = Register::from_bytes(index, buf)?;
                let scale = u8::from_bytes(index, buf)?;
                Ok(Operand::Sipb(base, idx, scale))
            }
            tag::SIMB => {
                let base = Register::from_bytes(index, buf)?;
                let idx = Register::from_bytes(index, buf)?;
                let scale = u8::from_bytes(index, buf)?;
                Ok(Operand::Simb(base, idx, scale))
            }
            tag::DSIPB => {
                let base = Register::from_bytes(index, buf)?;
                let idx = Register::from_bytes(index, buf)?;
                let scale = u8::from_bytes(index, buf)?;
                let disp = Offset::from_bytes(index, buf)?;
                Ok(Operand::Dsipb(base, idx, scale, disp))
            }
            tag::DSIMB => {
                let base = Register::from_bytes(index, buf)?;
                let idx = Register::from_bytes(index, buf)?;
                let scale = u8::from_bytes(index, buf)?;
                let disp = Offset::from_bytes(index, buf)?;
                Ok(Operand::Dsimb(base, idx, scale, disp))
            }
            tag::IMM8 => {
                let imm = u8::from_bytes(index, buf)?;
                Ok(Operand::Imm8(imm))
            }
            tag::IMM16 => {
                let imm = u16::from_bytes(index, buf)?;
                Ok(Operand::Imm16(imm))
            }
            tag::IMM32 => {
                let imm = u32::from_bytes(index, buf)?;
                Ok(Operand::Imm32(imm))
            }
            tag::IMM64 => {
                let imm = u64::from_bytes(index, buf)?;
                Ok(Operand::Imm64(imm))
            }
            _ => Err(Error::InvalidOperandTag(tag)),
        }
    }

    fn write_bytes(&self, buf: &mut Vec<u8>) {
        match self {
            Operand::Reg(reg) => {
                buf.push(tag::REG);
                reg.write_bytes(buf);
            }
            Operand::AbsMem(addr) => {
                buf.push(tag::ABS_MEM);
                addr.write_bytes(buf);
            }
            Operand::RegInd(reg) => {
                buf.push(tag::REG_IND);
                reg.write_bytes(buf);
            }
            Operand::RegRel(reg, offset) => {
                buf.push(tag::REG_REL);
                reg.write_bytes(buf);
                offset.write_bytes(buf);
            }
            Operand::Sipb(base, index, scale) => {
                buf.push(tag::SIPB);
                base.write_bytes(buf);
                index.write_bytes(buf);
                buf.push(*scale);
            }
            Operand::Simb(base, index, scale) => {
                buf.push(tag::SIMB);
                base.write_bytes(buf);
                index.write_bytes(buf);
                buf.push(*scale);
            }
            Operand::Dsipb(base, index, scale, disp) => {
                buf.push(tag::DSIPB);
                base.write_bytes(buf);
                index.write_bytes(buf);
                buf.push(*scale);
                disp.write_bytes(buf);
            }
            Operand::Dsimb(base, index, scale, disp) => {
                buf.push(tag::DSIMB);
                base.write_bytes(buf);
                index.write_bytes(buf);
                buf.push(*scale);
                disp.write_bytes(buf);
            }
            Operand::Imm8(imm) => {
                buf.push(tag::IMM8);
                imm.write_bytes(buf);
            }
            Operand::Imm16(imm) => {
                buf.push(tag::IMM16);
                imm.write_bytes(buf);
            }
            Operand::Imm32(imm) => {
                buf.push(tag::IMM32);
                imm.write_bytes(buf);
            }
            Operand::Imm64(imm) => {
                buf.push(tag::IMM64);
                imm.write_bytes(buf);
            }
        }
    }
}
