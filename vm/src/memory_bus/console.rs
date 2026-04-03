use isa::{
    mmio::CONSOLE_BASE,
    types::{Addr, WORD_SIZE, Word},
};

use crate::{error::Result, memory_bus::Device};

#[derive(Debug)]
pub struct Console;

impl Device for Console {
    fn read_raw(&self, _addr: Addr, _dst: &mut [u8], _size: usize) -> Result<()> {
        unimplemented!()
    }

    fn write_raw(&mut self, addr: Addr, src: &[u8], _size: usize) -> Result<()> {
        match addr {
            CONSOLE_BASE => {
                let c = char::from(src[0]);
                print!("{}", c);
            }
            _ => unimplemented!(),
        }
        Ok(())
    }
}
