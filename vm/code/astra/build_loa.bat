@echo off
cargo r -- astra2.3.bin < loa.s > stdout.txt

cargo r -- astra2.3.bin < out.s > stdout.txt

cargo r -p asm -- out.s > asm_stdout.txt

move out.bin loa.bin
