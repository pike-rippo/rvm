@echo off
echo [Stage 1]
cargo r -- astra2.2.bin < astra2.3.s > stdout.txt

echo [Stage 2] Assembling...
cargo r -p asm -- out.s > stdout.txt

move out.bin astra2.3.bin

echo Done.
