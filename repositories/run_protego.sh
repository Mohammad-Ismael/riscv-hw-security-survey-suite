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

REPO_DIR="protego-axi-iopmp"
REPO_URL="https://github.com/pulp-platform/axi-io-pmp.git"

# 1. Clone repository automatically if not present
if [ ! -d "$REPO_DIR" ]; then
    echo "[INFO] Repository '$REPO_DIR' not found. Cloning from $REPO_URL..."
    git clone "$REPO_URL" "$REPO_DIR"
    cd "$REPO_DIR"
    echo "[INFO] Fetching required submodules (common_cells, axi, register_interface)..."
    git submodule update --init --recursive src/axi src/common_cells src/register_interface
    cd "$SCRIPT_DIR"
fi

# 2. Stage C++ hardware testbench into the repository
if [ -f "tb_pmp.cpp" ]; then
    cp -u "tb_pmp.cpp" "$REPO_DIR/"
fi

cd "$REPO_DIR"

# 3. Compile SystemVerilog RTL with Verilator if simulator binary doesn't exist
if [ ! -f "obj_dir/Vpmp" ]; then
    echo "[INFO] Compiling Protego SystemVerilog RTL with Verilator..."
    verilator --cc --exe --build -j 4 -Wno-fatal \
        tb_pmp.cpp \
        src/pmp/include/riscv.sv \
        src/common_cells/src/cf_math_pkg.sv \
        src/common_cells/src/lzc.sv \
        src/pmp/pmp_entry.sv \
        src/pmp/pmp.sv \
        --top-module pmp
fi

# 4. Execute compiled hardware simulation testbench
echo "[INFO] Executing compiled Protego PMP simulation..."
./obj_dir/Vpmp

echo "======================================================================"
echo "  [Protego] Simulation finished successfully!                         "
echo "======================================================================"
