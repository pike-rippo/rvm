mod bus;
mod console;
mod memory;
mod page;

pub use bus::MemoryBus;
use isa::types::{Addr, WORD_SIZE};

use crate::{error::Result, value::Value};

pub trait Device {
    fn read_raw(&self, addr: Addr, dst: &mut [u8], size: usize) -> Result<()>;
    fn write_raw(&mut self, addr: Addr, src: &[u8], size: usize) -> Result<()>;
}

pub trait DeviceExt: Device {
    fn read<T: Value>(&self, addr: Addr) -> Result<T> {
        let mut buf = [0u8; WORD_SIZE as usize];
        let size = std::mem::size_of::<T>();
        self.read_raw(addr, &mut buf[..size], size)?;
        Ok(T::from_le_bytes(&buf[..size]))
    }

    fn write<T: Value>(&mut self, addr: Addr, value: T) -> Result<()> {
        let mut buf = [0u8; WORD_SIZE as usize];
        let size = std::mem::size_of::<T>();
        value.to_le_bytes(&mut buf[..size]);
        self.write_raw(addr, &buf[..size], size)?;
        Ok(())
    }
}

impl<D: Device + ?Sized> DeviceExt for D {}
