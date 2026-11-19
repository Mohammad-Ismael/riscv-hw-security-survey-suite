#!/usr/bin/env bash
# ==============================================================================
# CHERIoT-Ibex Verilator Hardware Simulation & Verification Runner
# Paper: "CHERIoT: Complete Memory Safety for Embedded Devices" (IEEE Micro / MICRO)
# Target: 32-bit RISC-V with 33-bit CHERI capabilities & hardware revocation
# ==============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"
export PATH="/home/mismael/.local/bin:$HOME/.local/bin:$PATH"

REPO_DIR="cheriot-ibex"
REPO_URL="https://github.com/microsoft/cheriot-ibex.git"
SIM_BIN="build/lowrisc_ibex_ibex_simple_system_0/sim-verilator/Vibex_simple_system"

echo "======================================================================"
echo "  [CHERIoT-Ibex] Running Processor Pipeline Verilator Simulation      "
echo "======================================================================"

# 1. Clone repository automatically if not present
if [ ! -d "$REPO_DIR" ]; then
    echo "[INFO] Repository '$REPO_DIR' not found. Cloning from $REPO_URL..."
    git clone "$REPO_URL" "$REPO_DIR"
fi

cd "$REPO_DIR"

# 2. Build simulator if binary does not exist
if [ ! -f "$SIM_BIN" ]; then
    echo "[INFO] Configuring FuseSoC and Verilator build targets for CHERIoT-Ibex..."
    # Ensure modern C++ standard for Verilator 5.x
    if [ -f "examples/simple_system/ibex_simple_system.core" ]; then
        sed -i 's/-std=c++11/-std=c++17/g' examples/simple_system/ibex_simple_system.core || true
    fi
    fusesoc --cores-root=. run --target=sim --setup --build lowrisc:ibex:ibex_simple_system --RV32E=0 --RV32M=ibex_pkg::RV32MFast
fi

CYCLES=${1:-500}
echo "[INFO] Running CHERIoT-Ibex core simulation for $CYCLES cycles..."
"$SIM_BIN" --term-after-cycles="$CYCLES"

echo "======================================================================"
echo "  [CHERIoT-Ibex] Simulation completed successfully!                   "
echo "======================================================================"
