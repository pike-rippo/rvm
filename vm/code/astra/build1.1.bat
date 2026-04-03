@echo off
echo [Stage 1] Transpiling Astra1.1...
cargo r -- astra1.0.bin < astra1.1.s > stdout.txt

echo [Stage 2] Assembling...
cargo r -p asm -- out.s

move out.bin astra1.1.bin

echo Done.