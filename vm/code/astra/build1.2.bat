@echo off
echo [Stage 1] Transpiling Astra1.2...
cargo r -- astra1.1.bin < astra1.2.s > stdout.txt

echo [Stage 2] Assembling...
cargo r -p asm -- out.s

move out.bin astra1.2.bin

echo Done.
