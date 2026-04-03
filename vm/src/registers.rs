use isa::{
    register::{FP, PC, REGISTER_SIZE, Register, SP, ZR},
    types::{Addr, Reg},
};

use crate::{Error, error::Result, flags::Flags};

#[derive(Debug, Default)]
pub struct Registers {
    pub gpr: [Reg; REGISTER_SIZE],
    pub pc: Addr,
    pub sp: Addr,
    pub fp: Addr,
    pub flags: Flags,
}

impl Registers {
    pub fn new(sp: Addr) -> Self {
        Self {
            sp,
            fp: sp,
            ..Default::default()
        }
    }

    pub fn read(&self, r: &Register) -> Result<Reg> {
        if !r.is_special() {
            Ok(self.gpr[check_id(r.id())?])
        } else {
            Ok(match r.id() {
                ZR => 0,
                PC => self.pc,
                SP => self.sp,
                FP => self.fp,
                _ => return Err(Error::InvalidRegisterId(r.id())),
            })
        }
    }

    pub fn write(&mut self, r: &Register, value: Reg) -> Result<()> {
        if !r.is_special() {
            self.gpr[check_id(r.id())?] = value;
        } else {
            match r.id() {
                ZR => {}
                PC => self.pc = value,
                SP => self.sp = value,
                FP => self.fp = value,
                _ => return Err(Error::InvalidRegisterId(r.id())),
            }
        }
        Ok(())
    }

    pub fn at(&self, id: u8) -> Result<Reg> {
        if id < REGISTER_SIZE as u8 {
            Ok(self.gpr[id as usize])
        } else {
            Err(Error::InvalidRegisterId(id))
        }
    }

    pub fn at_mut(&mut self, id: u8) -> Result<&mut Reg> {
        if id < REGISTER_SIZE as u8 {
            Ok(&mut self.gpr[id as usize])
        } else {
            Err(Error::InvalidRegisterId(id))
        }
    }
}

fn check_id(id: u8) -> Result<usize> {
    if id < REGISTER_SIZE as u8 {
        Ok(id as usize)
    } else {
        Err(Error::InvalidRegisterId(id))
    }
}
