@echo off
echo [Stage 1]
cargo r -- astra2.3.bin < test.s > stdout.txt

echo [Stage 2] Assembling...
cargo r -p asm -- out.s > stdout.txt

move out.bin test.bin

echo Done.
