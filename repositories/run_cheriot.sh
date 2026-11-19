#!/usr/bin/env bash
# ==============================================================================
# CHERIoT-Ibex Verilator Hardware Simulation & Verification Runner
# Paper: "CHERIoT: Complete Memory Safety for Embedded Devices" (IEEE Micro / MICRO)
# Target: 32-bit RISC-V with 33-bit CHERI capabilities & hardware revocation
# ==============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"
export PATH="/home/mismael/.local/bin:$PATH"

SIM_BIN="build/lowrisc_ibex_ibex_simple_system_0/sim-verilator/Vibex_simple_system"

echo "======================================================================"
echo "  [CHERIoT-Ibex] Running Processor Pipeline Verilator Simulation      "
echo "======================================================================"

if [ ! -f "$SIM_BIN" ]; then
    echo "[INFO] Building CHERIoT-Ibex simulator via FuseSoC..."
    bash build_cheriot.sh
fi

CYCLES=${1:-500}
echo "[INFO] Running CHERIoT-Ibex core simulation for $CYCLES cycles..."
"$SIM_BIN" --term-after-cycles="$CYCLES"

echo "======================================================================"
echo "  [CHERIoT-Ibex] Simulation completed successfully!                   "
echo "======================================================================"
