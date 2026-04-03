use std::fmt::DebugStruct;

use isa::{
    ByteCodec,
    instruction::Instruction,
    memory::{RED_ZONE, STACK_BOTTOM, STACK_TOP},
    modifier::{self, Modifier, ValueKind, Width},
    operand::Operand,
    types::{Addr, Offset, Reg, SWord, Word},
};

use crate::{
    alu::Alu,
    error::{Error, Result},
    flags::Flags,
    memory_bus::MemoryBus,
    registers::Registers,
    value::Value,
};

macro_rules! alu_unaop {
    ($self:expr, $op:ident, $modifier:expr, $dst:expr) => {{
        let kind: ValueKind = $modifier.into();
        match kind {
            ValueKind::U8 => $self.exec_alu_unaop(&$modifier, &$dst, Alu::$op::<u8>)?,
            ValueKind::I8 => $self.exec_alu_unaop(&$modifier, &$dst, Alu::$op::<i8>)?,
            ValueKind::U16 => $self.exec_alu_unaop(&$modifier, &$dst, Alu::$op::<u16>)?,
            ValueKind::I16 => $self.exec_alu_unaop(&$modifier, &$dst, Alu::$op::<i16>)?,
            ValueKind::U32 => $self.exec_alu_unaop(&$modifier, &$dst, Alu::$op::<u32>)?,
            ValueKind::I32 => $self.exec_alu_unaop(&$modifier, &$dst, Alu::$op::<i32>)?,
            ValueKind::U64 => $self.exec_alu_unaop(&$modifier, &$dst, Alu::$op::<u64>)?,
            ValueKind::I64 => $self.exec_alu_unaop(&$modifier, &$dst, Alu::$op::<i64>)?,
        }
    }};
}

macro_rules! alu_binop {
    ($self:expr, $op:ident, $modifier:expr, $dst:expr, $src:expr) => {{
        let kind: ValueKind = $modifier.into();
        match kind {
            ValueKind::U8 => $self.exec_alu_binop(&$modifier, &$dst, &$src, Alu::$op::<u8>)?,
            ValueKind::I8 => $self.exec_alu_binop(&$modifier, &$dst, &$src, Alu::$op::<i8>)?,
            ValueKind::U16 => $self.exec_alu_binop(&$modifier, &$dst, &$src, Alu::$op::<u16>)?,
            ValueKind::I16 => $self.exec_alu_binop(&$modifier, &$dst, &$src, Alu::$op::<i16>)?,
            ValueKind::U32 => $self.exec_alu_binop(&$modifier, &$dst, &$src, Alu::$op::<u32>)?,
            ValueKind::I32 => $self.exec_alu_binop(&$modifier, &$dst, &$src, Alu::$op::<i32>)?,
            ValueKind::U64 => $self.exec_alu_binop(&$modifier, &$dst, &$src, Alu::$op::<u64>)?,
            ValueKind::I64 => $self.exec_alu_binop(&$modifier, &$dst, &$src, Alu::$op::<i64>)?,
        }
    }};
}

macro_rules! cmp {
    ($self: expr, $t: ty, $dst: expr, $src: expr) => {{
        let a = $self.read::<$t>(&$dst)?;
        let b = $self.read::<$t>(&$src)?;
        Alu::sub(a, b, &mut $self.cpu.regs.flags);
        Ok(())
    }};
}

macro_rules! test {
    ($self: expr, $t: ty, $dst: expr, $src: expr) => {{
        let a = $self.read::<$t>(&$dst)?;
        let b = $self.read::<$t>(&$src)?;
        Alu::and(a, b, &mut $self.cpu.regs.flags);
        Ok(())
    }};
}

pub enum CpuTrap {
    Halt,
    SysCall,
}

#[derive(Debug)]
pub struct Cpu {
    pub regs: Registers,
}

impl Cpu {
    pub fn new() -> Self {
        Self {
            regs: Registers::new(STACK_TOP),
        }
    }
    pub fn set_pc(&mut self, pc: Addr) {
        self.regs.pc = pc;
    }

    pub fn step(&mut self, bus: &mut MemoryBus) -> Result<Option<CpuTrap>> {
        let mut rt = Runtime { cpu: self, bus };
        rt.step()
    }
}

pub struct Runtime<'a> {
    cpu: &'a mut Cpu,
    bus: &'a mut MemoryBus,
}

impl<'a> Runtime<'a> {
    pub fn new(cpu: &'a mut Cpu, bus: &'a mut MemoryBus) -> Self {
        Self { cpu, bus }
    }

    pub fn sp(&self) -> Reg {
        self.cpu.regs.sp
    }

    fn read<T: Value>(&mut self, src: &Operand) -> Result<T> {
        match src {
            Operand::Reg(r) => Ok(T::from_word(self.cpu.regs.read(r)?)),
            Operand::AbsMem(addr) => self.bus.read::<T>(*addr),
            Operand::Imm8(v) => Ok(T::from_word(*v as Word)),
            Operand::Imm16(v) => Ok(T::from_word(*v as Word)),
            Operand::Imm32(v) => Ok(T::from_word(*v as Word)),
            Operand::Imm64(v) => Ok(T::from_word(*v)),
            op => {
                let addr = self.effective_address(op)?;
                self.bus.read::<T>(addr)
            }
        }
    }

    fn effective_address(&mut self, src: &Operand) -> Result<Addr> {
        // println!("{:?}", src);
        match src {
            Operand::AbsMem(addr) => Ok(*addr),
            Operand::RegInd(r) => self.cpu.regs.read(r),
            Operand::RegRel(r, off) => {
                Ok((self.cpu.regs.read(&r)? as SWord + *off as SWord) as Addr)
            }
            Operand::Sipb(base, index, scale) => Ok((self.cpu.regs.read(&base)? as SWord
                + (self.cpu.regs.read(&index)? << scale) as SWord)
                as Addr),
            Operand::Simb(base, index, scale) => Ok((self.cpu.regs.read(&base)? as SWord
                - (self.cpu.regs.read(&index)? << scale) as SWord)
                as Addr),
            Operand::Dsipb(base, index, scale, disp) => Ok((self.cpu.regs.read(&base)? as SWord
                + (self.cpu.regs.read(&index)? << scale) as SWord
                + *disp as SWord)
                as Addr),
            Operand::Dsimb(base, index, scale, disp) => Ok((self.cpu.regs.read(&base)? as SWord
                - (self.cpu.regs.read(&index)? << scale) as SWord
                + *disp as SWord)
                as Addr),
            _ => unreachable!(),
        }
    }

    fn write<T: Value>(&mut self, dst: &Operand, value: T, modifier: &Modifier) -> Result<()> {
        match dst {
            Operand::Reg(r) => self.cpu.regs.write(r, modifier.extend(value.as_word())),
            Operand::AbsMem(addr) => self.bus.write::<T>(*addr, value),
            op if matches!(
                op,
                Operand::RegInd(_)
                    | Operand::RegRel(_, _)
                    | Operand::Sipb(_, _, _)
                    | Operand::Simb(_, _, _)
                    | Operand::Dsipb(_, _, _, _)
                    | Operand::Dsimb(_, _, _, _)
            ) =>
            {
                let addr = self.effective_address(op)?;
                self.bus.write::<T>(addr, value)
            }
            _ => Err(Error::InvalidDest),
        }
    }

    fn read_and_write(&mut self, src: &Operand, dst: &Operand, modifier: &Modifier) -> Result<()> {
        match modifier.width {
            Width::Byte => {
                let value = self.read::<u8>(&src)?;
                self.write::<u8>(&dst, value, &modifier)
            }
            Width::Word => {
                let value = self.read::<u16>(&src)?;
                self.write::<u16>(&dst, value, &modifier)
            }
            Width::DWord => {
                let value = self.read::<u32>(&src)?;
                self.write::<u32>(&dst, value, &modifier)
            }
            Width::QWord => {
                let value = self.read::<u64>(&src)?;
                self.write::<u64>(&dst, value, &modifier)
            }
        }
    }

    pub fn push<T: Value>(&mut self, value: T) -> Result<()> {
        self.cpu.regs.sp -= std::mem::size_of::<T>() as Addr;
        if self.cpu.regs.sp - RED_ZONE < STACK_BOTTOM {
            return Err(Error::StackOverflow);
        }
        self.bus.write::<T>(self.cpu.regs.sp, value)
    }

    fn pop<T: Value>(&mut self) -> Result<T> {
        if self.cpu.regs.sp == STACK_TOP {
            return Err(Error::StackEmpty);
        }
        let v = self.bus.read::<T>(self.cpu.regs.sp)?;
        self.cpu.regs.sp += std::mem::size_of::<T>() as Addr;
        Ok(v)
    }

    fn fetch<T: Value>(&mut self) -> Result<T> {
        let v = self.bus.read::<T>(self.cpu.regs.pc)?;
        self.cpu.regs.pc += std::mem::size_of::<T>() as Addr;
        Ok(v)
    }

    fn fetch_instruction(&mut self) -> Result<Instruction> {
        let mut index = self.cpu.regs.pc as usize;

        // println!("index: {index}");
        // let v = self.bus.read::<u8>(index as Addr).unwrap();
        // println!("memory: {}", v);
        // let v = self.bus.read::<u8>(5).unwrap();
        // assert!(v == 5);

        let i = Instruction::from_bytes(&mut index, &self.bus).map_err(|e| Error::IsaError(e))?;
        self.cpu.regs.pc = index as Addr;
        Ok(i)
    }

    fn step(&mut self) -> Result<Option<CpuTrap>> {
        let inst = self.fetch_instruction()?;
        println!("{:?}", inst);
        match inst {
            Instruction::Mov(modifier, dst, src) => self.handle_mov(modifier, dst, src)?,
            Instruction::Adr(modifier, dst, src) => self.handle_adr(modifier, dst, src)?,
            Instruction::Lea(modifier, dst, src) => self.handle_lea(modifier, dst, src)?,
            Instruction::Store(modifier, dst, src) => self.handle_store(modifier, dst, src)?,
            Instruction::Load(modifier, dst, src) => self.handle_load(modifier, dst, src)?,
            Instruction::Push(modifier, src) => self.handle_push(modifier, src)?,
            Instruction::Pop(modifier, dst) => self.handle_pop(modifier, dst)?,

            Instruction::Add(modifier, dst, src) => alu_binop!(self, add, modifier, dst, src),
            Instruction::Sub(modifier, dst, src) => alu_binop!(self, sub, modifier, dst, src),
            Instruction::Mul(modifier, dst, src) => alu_binop!(self, mul, modifier, dst, src),
            Instruction::Div(modifier, dst, src) => alu_binop!(self, div, modifier, dst, src),
            Instruction::Rem(modifier, dst, src) => alu_binop!(self, rem, modifier, dst, src),
            Instruction::Shl(modifier, dst, src) => alu_binop!(self, shl, modifier, dst, src),
            Instruction::Shr(modifier, dst, src) => alu_binop!(self, shr, modifier, dst, src),
            Instruction::Cmp(modifier, dst, src) => self.handle_cmp(modifier, dst, src)?,
            Instruction::Test(modifier, dst, src) => self.handle_test(modifier, dst, src)?,
            Instruction::Inc(modifier, op) => {
                let value = match modifier.width {
                    Width::Byte => self.read::<u8>(&op)? as u64,
                    Width::Word => self.read::<u16>(&op)? as u64,
                    Width::DWord => self.read::<u32>(&op)? as u64,
                    Width::QWord => self.read::<u64>(&op)?,
                };
                let value = Alu::apply::<u64>(&mut self.cpu.regs.flags, value.overflowing_add(1));
                self.write(&op, value, &modifier)?;
            }
            Instruction::Dec(modifier, op) => {
                let value = match modifier.width {
                    Width::Byte => self.read::<u8>(&op)? as u64,
                    Width::Word => self.read::<u16>(&op)? as u64,
                    Width::DWord => self.read::<u32>(&op)? as u64,
                    Width::QWord => self.read::<u64>(&op)?,
                };
                let value = Alu::apply::<u64>(&mut self.cpu.regs.flags, value.overflowing_sub(1));
                self.write(&op, value, &modifier)?;
            }

            Instruction::And(modifier, dst, src) => alu_binop!(self, and, modifier, dst, src),
            Instruction::Or(modifier, dst, src) => alu_binop!(self, or, modifier, dst, src),
            Instruction::Xor(modifier, dst, src) => alu_binop!(self, xor, modifier, dst, src),
            Instruction::Neg(modifier, op) => alu_unaop!(self, neg, modifier, op),

            Instruction::Jmp(modifier, op) => self.branch_if(modifier, op, true)?,
            Instruction::Jez(modifier, op) => {
                self.branch_if(modifier, op, self.cpu.regs.flags.zero)?
            }
            Instruction::Jnz(modifier, op) => {
                self.branch_if(modifier, op, !self.cpu.regs.flags.zero)?
            }
            Instruction::Jgz(modifier, op) => self.branch_if(
                modifier,
                op,
                !self.cpu.regs.flags.zero && !self.cpu.regs.flags.sign,
            )?,
            Instruction::Jgez(modifier, op) => self.branch_if(
                modifier,
                op,
                self.cpu.regs.flags.zero || !self.cpu.regs.flags.sign,
            )?,
            Instruction::Jlz(modifier, op) => {
                self.branch_if(modifier, op, self.cpu.regs.flags.sign)?
            }
            Instruction::Jlez(modifier, op) => self.branch_if(
                modifier,
                op,
                self.cpu.regs.flags.zero || self.cpu.regs.flags.sign,
            )?,
            Instruction::Js(modifier, op) => {
                self.branch_if(modifier, op, self.cpu.regs.flags.sign)?
            }
            Instruction::Jns(modifier, op) => {
                self.branch_if(modifier, op, !self.cpu.regs.flags.sign)?
            }

            Instruction::Call(op) => self.handle_call(op)?,
            Instruction::Ret() => self.handle_ret()?,

            Instruction::Nop() => {}

            Instruction::Syscall() => return Ok(Some(CpuTrap::SysCall)),
            Instruction::Halt() => return Ok(Some(CpuTrap::Halt)),
            _ => unimplemented!(),
        }
        Ok(None)
    }

    fn handle_mov(&mut self, modifier: Modifier, dst: Operand, src: Operand) -> Result<()> {
        let dst = dst.check_writable().ok_or(Error::NotWritable)?;
        let value = match modifier.width {
            Width::Byte => self.read::<u8>(&src)? as u64,
            Width::Word => self.read::<u16>(&src)? as u64,
            Width::DWord => self.read::<u32>(&src)? as u64,
            Width::QWord => self.read::<u64>(&src)?,
        };
        self.write(&dst, value, &modifier)
    }

    fn handle_adr(&mut self, modifier: Modifier, dst: Operand, off: Operand) -> Result<()> {
        let dst = dst.check_writable().ok_or(Error::NotWritable)?;
        let value = self.read::<u64>(&off)?;
        let addr = (self.cpu.regs.pc as SWord + value as SWord) as Addr;
        match modifier.width {
            Width::Byte => self.write::<u8>(&dst, addr as u8, &modifier),
            Width::Word => self.write::<u16>(&dst, addr as u16, &modifier),
            Width::DWord => self.write::<u32>(&dst, addr as u32, &modifier),
            Width::QWord => self.write::<u64>(&dst, addr, &modifier),
        }
    }

    fn handle_lea(&mut self, modifier: Modifier, dst: Operand, src: Operand) -> Result<()> {
        let dst = dst.check_writable().ok_or(Error::NotWritable)?;
        let addr = self.effective_address(&src)?;
        match modifier.width {
            Width::Byte => self.write::<u8>(&dst, addr as u8, &modifier),
            Width::Word => self.write::<u16>(&dst, addr as u16, &modifier),
            Width::DWord => self.write::<u32>(&dst, addr as u32, &modifier),
            Width::QWord => self.write::<u64>(&dst, addr, &modifier),
        }
    }

    fn handle_store(&mut self, modifier: Modifier, dst: Operand, src: Operand) -> Result<()> {
        let dst = dst.check_mem().ok_or(Error::NotMem)?;
        self.read_and_write(&src, &dst, &modifier)
    }

    fn handle_load(&mut self, modifier: Modifier, dst: Operand, src: Operand) -> Result<()> {
        let dst = dst.check_writable().ok_or(Error::NotWritable)?;
        let src = src.check_mem().ok_or(Error::NotMem)?;
        self.read_and_write(&src, &dst, &modifier)
    }

    fn handle_cmp(&mut self, modifier: Modifier, dst: Operand, src: Operand) -> Result<()> {
        let kind: ValueKind = modifier.into();
        match kind {
            ValueKind::U8 => cmp!(self, u8, dst, src),
            ValueKind::I8 => cmp!(self, i8, dst, src),
            ValueKind::U16 => cmp!(self, u16, dst, src),
            ValueKind::I16 => cmp!(self, i16, dst, src),
            ValueKind::U32 => cmp!(self, u32, dst, src),
            ValueKind::I32 => cmp!(self, i32, dst, src),
            ValueKind::U64 => cmp!(self, u64, dst, src),
            ValueKind::I64 => cmp!(self, i64, dst, src),
            _ => unimplemented!(),
        }
    }

    fn handle_test(&mut self, modifier: Modifier, dst: Operand, src: Operand) -> Result<()> {
        match modifier.width {
            Width::Byte => test!(self, u8, dst, src),
            Width::Word => test!(self, u16, dst, src),
            Width::DWord => test!(self, u32, dst, src),
            Width::QWord => test!(self, u64, dst, src),
        }
    }

    fn handle_push(&mut self, modifier: Modifier, src: Operand) -> Result<()> {
        match modifier.width {
            Width::Byte => {
                let value = self.read::<u8>(&src)?;
                self.push::<u8>(value)
            }
            Width::Word => {
                let value = self.read::<u16>(&src)?;
                self.push::<u16>(value)
            }
            Width::DWord => {
                let value = self.read::<u32>(&src)?;
                self.push::<u32>(value)
            }
            Width::QWord => {
                let value = self.read::<u64>(&src)?;
                self.push::<u64>(value)
            }
        }
    }

    fn handle_pop(&mut self, modifier: Modifier, dst: Operand) -> Result<()> {
        let value = match modifier.width {
            Width::Byte => self.pop::<u8>()? as u64,
            Width::Word => self.pop::<u16>()? as u64,
            Width::DWord => self.pop::<u32>()? as u64,
            Width::QWord => self.pop::<u64>()?,
        };
        self.write::<u64>(&dst, value, &modifier)
    }

    fn handle_call(&mut self, op: Operand) -> Result<()> {
        let addr = self.read::<Addr>(&op)?;
        self.push::<Addr>(self.cpu.regs.pc)?;
        self.cpu.regs.pc = addr;
        Ok(())
    }

    fn handle_ret(&mut self) -> Result<()> {
        let addr = self.pop::<Addr>()?;
        self.cpu.regs.pc = addr;
        Ok(())
    }

    fn branch_if(&mut self, modifier: Modifier, op: Operand, cond: bool) -> Result<()> {
        if cond {
            let addr = match modifier.width {
                Width::Byte => self.read::<u8>(&op)? as Addr,
                Width::Word => self.read::<u16>(&op)? as Addr,
                Width::DWord => self.read::<u32>(&op)? as Addr,
                Width::QWord => self.read::<u64>(&op)?,
            };
            self.cpu.regs.pc = addr;
        }
        Ok(())
    }

    fn exec_alu_binop<T: Value>(
        &mut self,
        modifier: &Modifier,
        dst: &Operand,
        src: &Operand,
        f: fn(T, T, &mut Flags) -> T,
    ) -> Result<()> {
        let a = self.read::<T>(&dst)?;
        let b = self.read::<T>(&src)?;

        let value = f(a, b, &mut self.cpu.regs.flags);
        self.write::<T>(&dst, value, modifier)
    }

    fn exec_alu_unaop<T: Value>(
        &mut self,
        modifier: &Modifier,
        op: &Operand,
        f: fn(T, &mut Flags) -> T,
    ) -> Result<()> {
        let a = self.read::<T>(&op)?;

        let value = f(a, &mut self.cpu.regs.flags);
        self.write::<T>(&op, value, modifier)
    }
}
