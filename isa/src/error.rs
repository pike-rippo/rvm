#[derive(Debug)]
pub enum Error {
    EndOfBuffer,
    InvalidOpcode(u8),
    InvalidOperandTag(u8),
    InvalidRegisterTagId(u8),
    InvalidRegisterId(u8),
}
