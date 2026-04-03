use isa::{
    memory::{self},
    syscall,
    types::{Addr, Reg, SWord, Word},
};

use crate::{
    Error,
    cpu::{Cpu, CpuTrap, Runtime},
    error::Result,
    file::FileManager,
    memory_bus::MemoryBus,
};

#[derive(Debug)]
pub struct Machine {
    pub cpu: Cpu,
    pub memory_bus: MemoryBus,
    file_manager: FileManager,
    heap_end: Addr,
}

impl Machine {
    pub fn new() -> Self {
        Self {
            cpu: Cpu::new(),
            memory_bus: MemoryBus::new(),
            file_manager: FileManager::new(),
            heap_end: 0,
        }
    }

    pub fn load_program(&mut self, data: &[u8]) {
        self.memory_bus.load_program(data);
        self.heap_end = data.len() as Addr;
    }

    pub fn load_args(&mut self, args: &[String]) {
        let mut ptrs = Vec::new();
        let len = args.len();
        let mut rt = Runtime::new(&mut self.cpu, &mut self.memory_bus);
        let argc = len as Word;
        rt.push(argc).unwrap();

        for _ in 0..len + 1 {
            rt.push(0u64).unwrap();
        }

        for arg in args.iter() {
            rt.push(0u8).unwrap();
            for b in arg.as_bytes().iter().rev() {
                rt.push(*b).unwrap();
            }
            ptrs.push(rt.sp());
        }

        drop(rt);

        for (i, ptr) in ptrs.iter().rev().enumerate() {
            self.memory_bus
                .write(self.cpu.regs.fp - 8 * (2 + i as u64), *ptr)
                .unwrap();
        }
    }

    fn handle_syscall(&mut self) -> Result<()> {
        match self.cpu.regs.at(0)? {
            syscall::OPEN => self.sys_open(),
            syscall::CLOSE => self.sys_close(),
            syscall::READ => self.sys_read(),
            syscall::WRITE => self.sys_write(),
            syscall::SBRK => self.sys_sbrk(),
            syscall::MMAP => self.sys_mmap(),
            syscall::MUNMAP => self.sys_munmap(),
            v => Err(Error::InvalidSyscall(v)),
        }
    }

    fn sys_open(&mut self) -> Result<()> {
        if self.sys_open_inner().is_err() {
            *self.cpu.regs.at_mut(0)? = Reg::MAX;
        }
        Ok(())
    }

    fn sys_open_inner(&mut self) -> Result<()> {
        let addr = self.cpu.regs.at(1)? as usize;
        let size = self.cpu.regs.at(2)? as usize;
        let path = self.memory_bus.read_sized_string(addr, size)?;
        let flags = self.cpu.regs.at(3)?;
        let fd = self.file_manager.open(&path, flags)?;
        *self.cpu.regs.at_mut(0)? = fd as Reg;
        Ok(())
    }

    fn sys_close(&mut self) -> Result<()> {
        let fd = self.cpu.regs.at(1)? as usize;
        if self.file_manager.close(fd).is_ok() {
            *self.cpu.regs.at_mut(0)? = 0;
        }
        Ok(())
    }

    fn sys_read(&mut self) -> Result<()> {
        let result = self.sys_read_inner();
        if result.is_err() {
            *self.cpu.regs.at_mut(0)? = 0;
            println!("{:?}", result);
        }
        Ok(())
    }

    fn sys_read_inner(&mut self) -> Result<()> {
        let fd = self.cpu.regs.at(1)? as usize;
        let addr = self.cpu.regs.at(2)? as usize;
        let size = self.cpu.regs.at(3)? as usize;

        let mut buf = &mut self.memory_bus[addr..addr + size];
        let read_size = self.file_manager.read(fd, &mut buf)?;
        *self.cpu.regs.at_mut(0)? = read_size as Reg;
        Ok(())
    }

    fn sys_write(&mut self) -> Result<()> {
        let result = self.sys_write_inner();
        if result.is_err() {
            *self.cpu.regs.at_mut(0)? = 0;
            println!("{:?}", result);
        }
        Ok(())
    }

    fn sys_write_inner(&mut self) -> Result<()> {
        let fd = self.cpu.regs.at(1)? as usize;
        let addr = self.cpu.regs.at(2)? as usize;
        let size = self.cpu.regs.at(3)? as usize;

        let mut buf = &mut self.memory_bus[addr..addr + size];
        let read_size = self.file_manager.write(fd, &mut buf)?;
        *self.cpu.regs.at_mut(0)? = read_size as Reg;
        Ok(())
    }

    fn sys_sbrk(&mut self) -> Result<()> {
        let inc = self.cpu.regs.at(1)? as SWord;
        let old = self.heap_end;
        self.heap_end = (self.heap_end as SWord + inc) as Addr;
        *self.cpu.regs.at_mut(0)? = old;
        Ok(())
    }

    fn sys_mmap(&mut self) -> Result<()> {
        let request_size = self.cpu.regs.at(1)? as usize;
        let aligned = memory::align_up(request_size);
        let addr = self.memory_bus.mmap(aligned).unwrap();
        *self.cpu.regs.at_mut(0)? = addr;
        Ok(())
    }

    fn sys_munmap(&mut self) -> Result<()> {
        let addr = self.cpu.regs.at(1)?;
        let size = self.cpu.regs.at(2)? as usize;
        let aligned = memory::align_up(size);
        self.memory_bus.munmap(addr, aligned).unwrap();
        Ok(())
    }

    pub fn run(&mut self) -> Result<()> {
        loop {
            if let Some(trap) = self.cpu.step(&mut self.memory_bus)? {
                match trap {
                    CpuTrap::Halt => return Ok(()),
                    CpuTrap::SysCall => self.handle_syscall()?,
                }
            }
        }
    }
}
