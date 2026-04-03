@echo off
echo [Stage 1] Transpiling Astra1.0...
cargo r -- astra0.3.bin < astra1.0.s > stdout.txt

echo [Stage 1] Transpiling Astra0.3...
cargo r -- astra0.2.bin < out.s > stdout.txt

echo [Stage 2] Transpiling Astra0.2...
cargo r -- astra0.1.bin < out.s > stdout.txt

echo [Stage 3] Transpiling Astra0.1...
cargo r -- astra0.0.bin < out.s > stdout.txt

echo [Stage 4] Assembling...
cargo r -p asm -- out.s

echo [Stage 4] Deploying...
move out.bin astra1.0.bin

echo Done.