use std::u8;

use isa::types::Word;

macro_rules! impl_memory_value {
    ($($t:ty),*) => {
        $(
            impl Value for $t {
                fn from_le_bytes(bytes: &[u8]) -> Self {
                    Self::from_le_bytes(bytes[..std::mem::size_of::<Self>()].try_into().unwrap())
                }

                fn to_le_bytes(self, dst: &mut [u8]) {
                    dst[..std::mem::size_of::<Self>()].copy_from_slice(&self.to_le_bytes());
                }

                fn as_word(self) -> Word {
                    self as Word
                }

                fn from_word(value: Word) -> Self {
                    value as Self
                }

                fn overflowing_add(self, rhs: Self) -> (Self, bool) {
                    self.overflowing_add(rhs)
                }

                fn overflowing_sub(self, rhs: Self) -> (Self, bool) {
                    self.overflowing_sub(rhs)
                }

                fn overflowing_mul(self, rhs: Self) -> (Self, bool) {
                    self.overflowing_mul(rhs)
                }

                fn overflowing_div(self, rhs: Self) -> (Self, bool) {
                    self.overflowing_div(rhs)
                }

                fn rem(self, rhs: Self) -> Self {
                    self % rhs
                }

                fn overflowing_shl(self, rhs: Self) -> (Self, bool) {
                    self.overflowing_shl(rhs as u32)
                }

                fn overflowing_shr(self, rhs: Self) -> (Self, bool) {
                    self.overflowing_shr(rhs as u32)
                }

                fn overflowing_neg(self) -> (Self, bool) {
                    self.overflowing_neg()
                }


                fn eq_zero(self) -> bool {
                    self == 0
                }

                fn sign(self) -> bool {
                    self & (1 << (Self::BITS - 1)) != 0
                }

                fn bit_and(self, rhs: Self) -> Self {
                    self & rhs
                }

                fn bit_or(self, rhs: Self) -> Self {
                    self | rhs
                }

                fn bit_xor(self, rhs: Self) -> Self {
                    self ^ rhs
                }
            }
        )*
    };
}

pub trait Value: Sized + Copy {
    fn from_le_bytes(bytes: &[u8]) -> Self;
    fn to_le_bytes(self, dst: &mut [u8]);
    fn as_word(self) -> Word;
    fn from_word(value: Word) -> Self;
    fn overflowing_add(self, rhs: Self) -> (Self, bool);
    fn overflowing_sub(self, rhs: Self) -> (Self, bool);
    fn overflowing_mul(self, rhs: Self) -> (Self, bool);
    fn overflowing_div(self, rhs: Self) -> (Self, bool);
    fn rem(self, rhs: Self) -> Self;
    fn overflowing_shl(self, rhs: Self) -> (Self, bool);
    fn overflowing_shr(self, rhs: Self) -> (Self, bool);
    fn overflowing_neg(self) -> (Self, bool);
    fn eq_zero(self) -> bool;
    fn sign(self) -> bool;
    fn bit_and(self, rhs: Self) -> Self;
    fn bit_or(self, rhs: Self) -> Self;
    fn bit_xor(self, rhs: Self) -> Self;
}

impl_memory_value!(u8, i8, u16, i16, u32, i32, u64, i64);
