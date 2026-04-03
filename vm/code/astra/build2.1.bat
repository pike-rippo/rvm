@echo off
echo [Stage 1]
cargo r -- astra2.0.bin < astra2.1.s > stdout.txt

echo [Stage 2] Assembling...
cargo r -p asm -- out.s > stdout.txt

move out.bin astra2.1.bin

echo Done.
