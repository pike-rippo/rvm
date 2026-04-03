#[macro_export]
macro_rules! debug_unwrap {
    ($expr:expr $(,)?) => {
        if cfg!(debug_assertions) {
            $expr.expect(concat!("unwrap failed at ", file!(), ":", line!()))
        } else {
            $expr?
        }
    };
}
