use crate::types::Addr;

pub const MEMORY_SIZE: usize = 0x10_0000;

pub const SBRK_SIZE: usize = 1024 * 64;
pub const SBRK_TOP: Addr = 0;
pub const SBRK_BOTTOM: Addr = SBRK_SIZE as Addr;

pub const STACK_SIZE: usize = 1024 * 64;
pub const STACK_TOP: Addr = MEMORY_SIZE as Addr;
pub const STACK_BOTTOM: Addr = (MEMORY_SIZE - STACK_SIZE) as Addr;

pub const HEAP_TOP: Addr = SBRK_BOTTOM;
pub const HEAP_BOTTOM: Addr = STACK_BOTTOM;
pub const HEAP_SIZE: usize = (HEAP_BOTTOM - HEAP_TOP) as usize;

pub const PAGE_SIZE: usize = 1024 * 4;
pub const PAGE_COUNT: usize = HEAP_SIZE / PAGE_SIZE;

pub const RED_ZONE: u64 = 64;

pub fn page_to_addr(page_idx: usize) -> Addr {
    HEAP_TOP + (page_idx * PAGE_SIZE) as Addr
}

pub fn addr_to_page(addr: Addr) -> usize {
    ((addr - HEAP_TOP) as usize / PAGE_SIZE) as usize
}

pub fn is_page_aligned(addr: Addr) -> bool {
    // addr % (PAGE_SIZE as Addr) == 0
    (addr & (PAGE_SIZE as Addr - 1)) == 0
}

pub fn align_up(size: usize) -> usize {
    (size + PAGE_SIZE - 1) & !(PAGE_SIZE - 1)
}

pub fn align_down(size: usize) -> usize {
    size & !(PAGE_SIZE - 1)
}
