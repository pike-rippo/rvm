use std::ops::{Deref, DerefMut};

use isa::{
    memory::{self, HEAP_BOTTOM, HEAP_TOP, PAGE_SIZE},
    mmio::{CONSOLE_BASE, CONSOLE_END, RAM_BASE, RAM_END},
    types::Addr,
};

use crate::{
    Error,
    error::Result,
    memory_bus::{DeviceExt, console::Console, memory::Memory, page::PageManager},
    value::Value,
};

#[derive(Debug)]
pub struct MemoryBus {
    page_manager: PageManager,
    memory: Memory,
    console: Console,
    program: Addr,
}

impl MemoryBus {
    pub fn new() -> Self {
        Self {
            page_manager: PageManager::new(),
            memory: Memory::new(),
            console: Console,
            program: 0,
        }
    }

    pub fn load_program(&mut self, data: &[u8]) {
        self.program = data.len() as Addr;
        self.memory.load_program(data);
    }

    pub fn load(&mut self, addr: Addr, data: &[u8]) {
        self.memory.load(addr, data);
    }

    pub fn read_string(&self, addr: Addr) -> Result<String> {
        self.memory.read_string(addr)
    }

    pub fn read_sized_string(&self, addr: usize, size: usize) -> Result<String> {
        self.memory.read_sized_string(addr, size)
    }

    pub fn read<T: Value>(&self, addr: Addr) -> Result<T> {
        match addr {
            RAM_BASE..RAM_END => self.memory.read::<T>(addr),
            CONSOLE_BASE..CONSOLE_END => self.console.read::<T>(addr),
            _ => Err(Error::InvalidAddress(addr)),
        }
    }

    pub fn write<T: Value>(&mut self, addr: Addr, value: T) -> Result<()> {
        match addr {
            a if a < self.program => Err(Error::SegmentationFault),
            RAM_BASE..RAM_END => self.memory.write::<T>(addr, value),
            CONSOLE_BASE..CONSOLE_END => self.console.write::<T>(addr, value),
            _ => Err(Error::InvalidAddress(addr)),
        }
    }

    pub fn mmap(&mut self, size: usize) -> Result<Addr> {
        if size == 0 || size % PAGE_SIZE != 0 {
            return Err(Error::InvalidParameter);
        }
        let page_count = size / PAGE_SIZE;
        match self.page_manager.alloc_pages(page_count) {
            Some(addr) => Ok(addr),
            None => Err(Error::CannotAllocateMemory),
        }
    }

    pub fn munmap(&mut self, addr: Addr, size: usize) -> Result<()> {
        if addr < HEAP_TOP || addr >= HEAP_BOTTOM || size % PAGE_SIZE != 0 {
            return Err(Error::InvalidParameter);
        }
        self.page_manager.free_pages(addr, size)
    }
}

impl Deref for MemoryBus {
    type Target = [u8];
    fn deref(&self) -> &Self::Target {
        &self.memory
    }
}

impl DerefMut for MemoryBus {
    fn deref_mut(&mut self) -> &mut Self::Target {
        &mut self.memory
    }
}
