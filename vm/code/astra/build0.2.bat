@echo off
echo [Stage 1] Transpiling Astra0.2...
cargo r -- astra0.1.bin < astra0.2.s > stdout.txt

echo [Stage 2] Transpiling Astra0.1...
cargo r -- astra0.0.bin < out.s > stdout.txt

echo [Stage 3] Assembling...
cargo r -p asm -- out.s

echo [Stage 4] Deploying...
move out.bin astra0.2.bin

echo Done.