use isa::{
    Error as IsaError,
    types::{Addr, Reg},
};

pub type Result<T> = std::result::Result<T, Error>;

#[derive(Debug)]
pub enum Error {
    InvalidOpCode(u8),
    InvalidOperandTag(u8),
    InvalidSyscall(Reg),
    InvalidRegisterId(u8),
    InvalidAddress(Addr),
    InvalidParameter,
    OutOfBounds(usize),
    SegmentationFault,
    FileNotFound,
    FileNotOpend,
    CannotOpenFile,
    CannotReadFile,
    CannotWriteFile,
    CannotAllocateMemory,
    NotWritable,
    NotReg,
    NotRegOrImm,
    NotMem,
    NotMemOrImm,
    InvalidDest,
    StackOverflow,
    StackEmpty,

    IsaError(IsaError),
}
