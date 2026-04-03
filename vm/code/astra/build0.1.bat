@echo off
echo [Stage 1] Transpiling Astra0.1...
cargo r -- astra0.0.bin < astra0.1.s > stdout.txt

echo [Stage 2] Assembling...
cargo r -p asm -- out.s

echo [Stage 3] Deploying...
move out.bin astra0.1.bin

echo Done.