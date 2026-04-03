mod error;
pub mod instruction;
pub mod memory;
pub mod mmio;
pub mod modifier;
pub mod operand;
pub mod register;
pub mod syscall;
pub mod types;
mod value_kind;

pub use error::Error;
pub use value_kind::ValueKind;

pub trait ByteCodec: Sized {
    type Error;
    fn from_bytes(index: &mut usize, buf: &[u8]) -> Result<Self, Self::Error>;
    fn write_bytes(&self, buf: &mut Vec<u8>);
}

macro_rules! impl_byte_codec {
    ($size:expr, $($typ:ty),+) => {
        $(impl ByteCodec for $typ {
            type Error = Error;

            fn from_bytes(index: &mut usize, buf: &[u8]) -> Result<Self, Self::Error> {
                let start = *index;
                let end = start + $size;

                let bytes: [u8; $size] = buf
                    .get(start..end)
                    .ok_or(Error::EndOfBuffer)?
                    .try_into()
                    .unwrap();
                *index = end;

                Ok(<$typ>::from_le_bytes(bytes))
            }

            fn write_bytes(&self, buf: &mut Vec<u8>) {
                buf.extend_from_slice(&self.to_le_bytes());
            }
        })*
    };
}

impl_byte_codec!(1, u8, i8);
impl_byte_codec!(2, u16, i16);
impl_byte_codec!(4, u32, i32);
impl_byte_codec!(8, u64, i64);
