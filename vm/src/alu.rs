use std::ops::Rem;

use crate::{flags::Flags, value::Value};

pub struct Alu;

impl Alu {
    pub fn add<T: Value>(a: T, b: T, flags: &mut Flags) -> T {
        Alu::apply(flags, a.overflowing_add(b))
    }

    pub fn sub<T: Value>(a: T, b: T, flags: &mut Flags) -> T {
        Alu::apply(flags, a.overflowing_sub(b))
    }
    pub fn mul<T: Value>(a: T, b: T, flags: &mut Flags) -> T {
        Alu::apply(flags, a.overflowing_mul(b))
    }

    pub fn div<T: Value>(a: T, b: T, flags: &mut Flags) -> T {
        Alu::apply(flags, a.overflowing_div(b))
    }

    pub fn rem<T: Value>(a: T, b: T, flags: &mut Flags) -> T {
        Alu::apply(flags, (a.rem(b), false))
    }

    pub fn shl<T: Value>(a: T, b: T, flags: &mut Flags) -> T {
        Alu::apply(flags, a.overflowing_shl(b))
    }

    pub fn shr<T: Value>(a: T, b: T, flags: &mut Flags) -> T {
        Alu::apply(flags, a.overflowing_shr(b))
    }

    pub fn and<T: Value>(a: T, b: T, flags: &mut Flags) -> T {
        Alu::apply(flags, (a.bit_and(b), false))
    }

    pub fn or<T: Value>(a: T, b: T, flags: &mut Flags) -> T {
        Alu::apply(flags, (a.bit_or(b), false))
    }

    pub fn xor<T: Value>(a: T, b: T, flags: &mut Flags) -> T {
        Alu::apply(flags, (a.bit_xor(b), false))
    }

    pub fn neg<T: Value>(a: T, flags: &mut Flags) -> T {
        Alu::apply(flags, a.overflowing_neg())
    }

    pub fn apply<T: Value>(flags: &mut Flags, r: (T, bool)) -> T {
        let (res, carry) = r;
        update(flags, res, carry);
        res
    }
}

fn update<T: Value>(flags: &mut Flags, res: T, carry: bool) {
    flags.zero = res.eq_zero();
    flags.sign = res.sign();
    flags.carry = carry;
}
