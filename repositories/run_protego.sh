#!/usr/bin/env bash
# ==============================================================================
# Protego AXI-IOPMP Verilator Hardware Simulation & Verification Runner
# Paper: "Protego: A Low-Overhead Open-Source IO Physical Memory Protection Unit for RISC-V"
# ==============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "======================================================================"
echo "  [Protego] Running Hardware PMP Permission Engine Verilator Simulation"
echo "======================================================================"

# If simulator binary doesn't exist, build it
if [ ! -f "obj_dir/Vpmp" ]; then
    echo "[INFO] Compiling SystemVerilog RTL with Verilator..."
    verilator --cc --exe --build -j 4 -Wno-fatal \
        tb_pmp.cpp \
        src/pmp/include/riscv.sv \
        src/common_cells/src/cf_math_pkg.sv \
        src/common_cells/src/lzc.sv \
        src/pmp/pmp_entry.sv \
        src/pmp/pmp.sv \
        --top-module pmp
fi

echo "[INFO] Executing compiled Protego PMP simulation..."
./obj_dir/Vpmp

echo "======================================================================"
echo "  [Protego] Simulation finished successfully!"
echo "======================================================================"
