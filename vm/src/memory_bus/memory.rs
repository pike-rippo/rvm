use std::ops::{Add, Deref, DerefMut};

use isa::{memory::*, types::Addr};

use crate::{
    Error,
    error::Result,
    memory_bus::{Device, DeviceExt},
};

#[derive(Debug)]
pub struct Memory {
    data: Vec<u8>,
}

impl Memory {
    pub fn new() -> Self {
        let data = vec![0; MEMORY_SIZE];
        Self { data }
    }

    pub fn len(&self) -> usize {
        self.data.len()
    }

    pub fn load_program(&mut self, program: &[u8]) {
        self.data[0..program.len()].copy_from_slice(program);
    }

    pub fn load(&mut self, addr: Addr, data: &[u8]) {
        let a = addr as usize;
        self.data[a..a + data.len()].copy_from_slice(data);
    }

    pub fn read_string(&self, addr: Addr) -> Result<String> {
        let mut s = String::new();
        let mut cur = addr as usize;
        while cur < self.data.len() {
            let c = self.data[cur] as char;
            if c == '\0' {
                break;
            }
            s.push(c);
            cur += 1;
        }
        Ok(s)
    }

    pub fn read_sized_string(&self, addr: usize, size: usize) -> Result<String> {
        let mut s = String::new();
        let mut cur = addr;
        while cur < self.data.len() && cur < addr + size {
            let c = self.data[cur] as char;
            s.push(c);
            cur += 1;
        }
        Ok(s)
    }
}

impl Device for Memory {
    fn read_raw(&self, addr: Addr, dst: &mut [u8], size: usize) -> Result<()> {
        let addr = addr as usize;
        let tail = addr + size;
        if tail > self.data.len() {
            return Err(Error::OutOfBounds(addr));
        }
        dst.copy_from_slice(&self.data[addr..tail]);
        Ok(())
    }

    fn write_raw(&mut self, addr: Addr, src: &[u8], size: usize) -> Result<()> {
        // if addr < SBRK_BOTTOM {
        //     return Err(Error::SegmentationFault);
        // }
        let addr = addr as usize;
        let tail = addr + size;
        if tail > self.data.len() {
            return Err(Error::OutOfBounds(addr));
        }
        self.data[addr..addr + size].copy_from_slice(src);
        Ok(())
    }
}

impl Deref for Memory {
    type Target = [u8];

    fn deref(&self) -> &Self::Target {
        &self.data
    }
}

impl DerefMut for Memory {
    fn deref_mut(&mut self) -> &mut Self::Target {
        self.data.as_mut_slice()
    }
}
