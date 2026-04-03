// #[cfg(feature = "word32")]
// pub type Word = u32;
// #[cfg(feature = "word32")]
// pub type SWord = i32;

// #[cfg(feature = "word64")]
// pub type Word = u64;
// #[cfg(feature = "word64")]
// pub type SWord = i64;

use crate::{ByteCodec, Error};

// #[cfg(not(any(feature = "word32", feature = "word64")))]
// pub type Word = u64;
// #[cfg(not(any(feature = "word32", feature = "word64")))]
// pub type SWord = i64;
pub type Word = u64;
pub type SWord = i64;
pub type Addr = Word;
pub type Reg = Word;
pub type Imm = Word;
pub type Offset = SWord;

pub static WORD_SIZE: Word = std::mem::size_of::<Word>() as Word;
pub static OFFSET_SIZE: Word = std::mem::size_of::<Offset>() as Word;

// impl ByteCodec for Word {
//     type Error = Error;

//     fn from_bytes(index: &mut usize, buf: &[u8]) -> Result<Self, Self::Error> {
//         let start = *index;
//         let end = start + 8;

//         let bytes: [u8; 8] = buf
//             .get(start..end)
//             .ok_or(Error::EndOfBuffer)?
//             .try_into()
//             .unwrap();
//         *index = end;

//         Ok(u64::from_le_bytes(bytes))
//     }

//     fn write_bytes(&self, buf: &mut Vec<u8>) {
//         buf.extend_from_slice(&self.to_le_bytes());
//     }
// }

// impl ByteCodec for SWord {
//     type Error = Error;

//     fn from_bytes(index: &mut usize, buf: &[u8]) -> Result<Self, Self::Error> {
//         let start = *index;
//         let end = start + 8;
//         let size = std::mem::size_of::<Self>();

//         let bytes: [u8; 8] = buf
//             .get(start..end)
//             .ok_or(Error::EndOfBuffer)?
//             .try_into()
//             .unwrap();
//         *index = end;

//         Ok(i64::from_le_bytes(bytes))
//     }

//     fn write_bytes(&self, buf: &mut Vec<u8>) {
//         buf.extend_from_slice(&self.to_le_bytes());
//     }
// }

// impl ByteCodec for u8 {
//     type Error = Error;

//     fn from_bytes(index: &mut usize, buf: &[u8]) -> Result<Self, Self::Error> {
//         let value = buf.get(*index).ok_or(Error::EndOfBuffer)?;
//         *index += 1;
//         Ok(*value)
//     }

//     fn write_bytes(&self, buf: &mut Vec<u8>) {
//         buf.push(*self);
//     }
// }

// impl ByteCodec for i16 {
//     type Error = Error;

//     fn from_bytes(index: &mut usize, buf: &[u8]) -> Result<Self, Self::Error> {
//         let start = *index;
//         let end = start + 2;

//         let bytes: [u8; 2] = buf
//             .get(start..end)
//             .ok_or(Error::EndOfBuffer)?
//             .try_into()
//             .unwrap();
//         *index = end;

//         Ok(i16::from_le_bytes(bytes))
//     }

//     fn write_bytes(&self, buf: &mut Vec<u8>) {
//         buf.extend_from_slice(&self.to_le_bytes());
//     }
// }
