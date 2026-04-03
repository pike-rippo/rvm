use isa::{
    memory::{self, PAGE_COUNT},
    types::Addr,
};

use crate::{Error, error::Result};

#[derive(Debug)]
pub struct PageManager {
    bitmap: Vec<u8>,
}

impl PageManager {
    pub fn new() -> Self {
        Self {
            bitmap: vec![0; PAGE_COUNT / 8],
        }
    }

    fn is_used(&self, page_idx: usize) -> bool {
        let (byte_idx, bit_idx) = get_idx(page_idx);
        (self.bitmap[byte_idx] & (1 << bit_idx)) != 0
    }

    fn set_used(&mut self, page_idx: usize) {
        let (byte_idx, bit_idx) = get_idx(page_idx);
        self.bitmap[byte_idx] |= 1 << bit_idx;
    }

    fn set_free(&mut self, page_idx: usize) {
        let (byte_idx, bit_idx) = get_idx(page_idx);
        self.bitmap[byte_idx] &= !(1 << bit_idx);
    }

    fn find_free_pages(&self, count: usize) -> Option<usize> {
        let mut found_count = 0;
        let mut start_page = 0;

        for i in 0..PAGE_COUNT {
            if !self.is_used(i) {
                if found_count == 0 {
                    start_page = i;
                }
                found_count += 1;
                if found_count == count {
                    return Some(start_page);
                }
            } else {
                found_count = 0;
            }
        }

        None
    }

    pub fn alloc_pages(&mut self, count: usize) -> Option<Addr> {
        debug_assert!(count > 0);
        let start_idx = self.find_free_pages(count)?;
        for i in 0..count {
            self.set_used(start_idx + i);
        }

        Some(memory::page_to_addr(start_idx))
    }

    pub fn free_pages(&mut self, top_addr: Addr, count: usize) -> Result<()> {
        debug_assert!(count > 0);

        if !memory::is_page_aligned(top_addr) {
            return Err(Error::InvalidParameter);
        }
        let start_idx = memory::addr_to_page(top_addr);
        for i in 0..count {
            self.set_free(start_idx + i);
        }
        Ok(())
    }
}

fn get_idx(page_idx: usize) -> (usize, usize) {
    let byte_idx = page_idx / 8;
    let bit_idx = page_idx % 8;

    (byte_idx, bit_idx)
}
