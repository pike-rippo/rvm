use crate::types::Reg;

const _UNUSED: Reg = 0x00;

/// # Args
/// * %R1: char* path
/// * %R2: buffer size
/// * %R3: flag
///
/// # Return
/// * %R0: -1 or FD
pub const OPEN: Reg = 0x01;

/// # Args
/// * %R1: FD
///
/// # Return
/// * R0: 0 on success
pub const CLOSE: Reg = 0x02;

/// # Args
/// * %R1: FD
/// * %R2: char* buffer
/// * %R3: buffer size
///
/// # Return
/// * %R0: actual read bytes
pub const READ: Reg = 0x03;

/// # Args
/// * %R1: FD
/// * %R2: char*
/// * %R3: buffer size
///
/// # Return
/// * %R0: actual written bytes
pub const WRITE: Reg = 0x04;

/// # Args
/// * %R1: increment/decrement size
///
/// # Return
/// * %R0: previous heap top address
pub const SBRK: Reg = 0x10;

/// # Args
/// * %R1: request size
///
/// # Return
/// * %R0: previous heap top address
pub const MMAP: Reg = 0x11;

/// # Args
/// * %R1: addr
/// * %R2: size
///
/// # Return
pub const MUNMAP: Reg = 0x12;

pub mod open_options {
    use crate::types::Reg;

    pub const READ_ONLY: Reg = 0x0000;
    pub const WRITE_ONLY: Reg = 0x0001;
    pub const READ_WRITE: Reg = 0x0002;
    pub const CREATE: Reg = 0x00040;
    pub const TRUNCATE: Reg = 0x0200;
    pub const APPEND: Reg = 0x0400;
}
