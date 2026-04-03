@echo off
echo [Stage 1]
cargo r -- astra2.3.bin < astra2.4.s > stdout.txt

echo [Stage 2] Assembling...
cargo r -p asm -- out.s > asm_stdout.txt

move out.bin astra2.4.bin

echo Done.
