use crate::types::Addr;

pub const RAM_SIZE: usize = 0x8000_0000;
pub const RAM_BASE: Addr = 0x0000_0000;
pub const RAM_END: Addr = RAM_BASE + RAM_SIZE as Addr;

pub const CONSOLE_SIZE: usize = 0x0000_0100;
pub const CONSOLE_BASE: Addr = RAM_END;
pub const CONSOLE_END: Addr = CONSOLE_BASE + CONSOLE_SIZE as Addr;
