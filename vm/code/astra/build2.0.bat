@echo off
echo [Stage 1] Transpiling Astra2.0...
cargo r -- astra1.2.bin < astra2.0.s > stdout.txt

echo [Stage 2] Assembling...
cargo r -p asm -- out.s > stdout.txt

move out.bin astra2.0.bin

echo Done.
