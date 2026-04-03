use std::{
    collections::HashMap,
    fs::{File, OpenOptions},
    io::{Read, Write},
    path::{Path, PathBuf},
};

use isa::syscall::open_options::{APPEND, CREATE, READ_ONLY, READ_WRITE, TRUNCATE, WRITE_ONLY};
use util::debug_unwrap;

use crate::{Error, error::Result};

// pub trait IoSream: Read + Write {
//     fn read(&mut self, buf: &mut [u8]) -> Result<usize> {
//         Read::read(self, buf).or(Err(Error::CouldNotReadFile))
//     }

//     fn write(&mut self, buf: &[u8]) -> Result<usize> {
//         Write::write(self, buf).or(Err(Error::CouldNotWriteFile))
//     }
// }

// impl<T: Read + Write> IoSream for T {}

#[derive(Debug, Default)]
pub struct FileManager {
    files: HashMap<usize, File>,
}

impl FileManager {
    pub fn new() -> Self {
        Self::default()
    }

    pub fn open(&mut self, path: &str, flags: u64) -> Result<usize> {
        let path = Path::new(path);
        // println!("Opening file: {:?}", path);

        let options = translate_flags(flags);
        let file = options.open(path).map_err(|_| Error::CannotOpenFile)?;
        // let file = debug_unwrap!(options.open(path).map_err(|_| Error::CouldNotOpenFile));
        let mut fd = 3;
        while self.files.contains_key(&fd) {
            fd += 1;
        }
        self.files.insert(fd, file);
        Ok(fd)
    }

    pub fn close(&mut self, fd: usize) -> Result<()> {
        self.files.remove(&fd).ok_or(Error::FileNotOpend)?;
        Ok(())
    }

    pub fn read(&mut self, fd: usize, buf: &mut [u8]) -> Result<usize> {
        match fd {
            0 => std::io::stdin()
                .read(buf)
                .map_err(|_| Error::CannotReadFile),
            1 | 2 => Err(Error::CannotReadFile),
            _ => {
                let file = self.files.get_mut(&fd).ok_or(Error::FileNotOpend)?;
                file.read(buf).or(Err(Error::CannotReadFile))
            }
        }
    }

    pub fn write(&mut self, fd: usize, buf: &[u8]) -> Result<usize> {
        match fd {
            0 => Err(Error::CannotWriteFile),
            1 => {
                let size = std::io::stdout()
                    .write(buf)
                    .map_err(|_| Error::CannotWriteFile)?;
                std::io::stdout().flush().ok();
                Ok(size)
            }
            2 => {
                let size = std::io::stderr()
                    .write(buf)
                    .map_err(|_| Error::CannotWriteFile)?;
                std::io::stderr().flush().ok();
                Ok(size)
            }
            _ => {
                let file = self.files.get_mut(&fd).ok_or(Error::FileNotOpend)?;
                file.write(buf).map_err(|_| Error::CannotWriteFile)
            }
        }
    }
}

fn translate_flags(value: u64) -> OpenOptions {
    let mut options = OpenOptions::new();

    let mode = value & 0x0003;
    match mode {
        READ_ONLY => options.read(true),
        WRITE_ONLY => options.write(true),
        READ_WRITE => options.read(true).write(true),
        _ => &mut options,
    };

    if value & CREATE != 0 {
        options.create(true);
    }
    if value & APPEND != 0 {
        options.append(true);
    }
    if value & TRUNCATE != 0 {
        options.truncate(true);
    }

    options
}
