#!/usr/bin/env bash
set -e

export PATH="/home/mismael/.local/bin:$PATH"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "======================================================"
echo "  CHERIoT-Ibex FuseSoC & Verilator Simulation Builder  "
echo "  Core: 32-bit RISC-V with 33-bit CHERI Capabilities   "
echo "======================================================"

fusesoc --cores-root=. run --target=sim --setup --build lowrisc:ibex:ibex_simple_system --RV32E=0 --RV32M=ibex_pkg::RV32MFast

echo "======================================================"
echo "  CHERIoT-Ibex Simulator Built Successfully!          "
echo "  Executable: build/lowrisc_ibex_ibex_simple_system_0/sim-verilator/Vibex_simple_system"
echo "======================================================"
