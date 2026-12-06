#!/usr/bin/env bash
# ==============================================================================
# Master Hardware Simulation & Verification Runner for Surveyed Open-Source Architectures
# Survey: "Hardware-Assisted Sensitive Data Protection in Open-Source RISC-V Edge Processors"
# Journal: IEEE Internet of Things Journal
# Authors: Ayman Hroub and Mohammad Ismael
# ==============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "======================================================================"
echo "  IEEE IoT-J Survey: Open-Source Hardware Verification & Simulation   "
echo "======================================================================"
echo "Host OS:   $(uname -s) $(uname -m)"
echo "Timestamp: $(date)"

# 1. Check OS Environment
if [[ "$(uname -s)" != "Linux" ]]; then
    echo ""
    echo "[ERROR] These hardware simulation scripts require a Linux or WSL2 environment."
    echo "[HINT]  On Windows, you can simply run: run_in_wsl.bat (or run 'wsl' in PowerShell)."
    exit 1
fi

# 2. Check for EDA Toolchain Prerequisites
MISSING_TOOLS=()
command -v verilator >/dev/null 2>&1 || MISSING_TOOLS+=("verilator")
command -v yosys >/dev/null 2>&1 || MISSING_TOOLS+=("yosys")
command -v g++ >/dev/null 2>&1 || MISSING_TOOLS+=("g++")
command -v git >/dev/null 2>&1 || MISSING_TOOLS+=("git")

if [ ${#MISSING_TOOLS[@]} -ne 0 ]; then
    echo ""
    echo "[WARNING] The following required EDA tools are missing: ${MISSING_TOOLS[*]}"
    echo "[ACTION]  Running automatic setup via ./setup_environment.sh..."
    if [ -f "./setup_environment.sh" ]; then
        bash "./setup_environment.sh"
    else
        echo "[ERROR] ./setup_environment.sh not found. Please install: ${MISSING_TOOLS[*]}"
        exit 1
    fi
fi

echo "Verilator: $(verilator --version 2>/dev/null || echo 'Not found')"
echo "Yosys:     $(yosys --version 2>/dev/null | head -n 1 || echo 'Not found')"
echo "======================================================================"

PASSED_COUNT=0
TOTAL_COUNT=0

run_test() {
    local name="$1"
    local dir="$2"
    local script="$3"
    
    TOTAL_COUNT=$((TOTAL_COUNT + 1))
    echo ""
    echo ">>> Target [$TOTAL_COUNT]: $name..."
    if [ -f "$dir/$script" ]; then
        if bash "$dir/$script"; then
            echo "[SUCCESS] $name passed verification!"
            PASSED_COUNT=$((PASSED_COUNT + 1))
        else
            echo "[FAILED] $name simulation failed!"
        fi
    else
        echo "[SKIPPED] $dir/$script not found."
    fi
}

# 1. Protego AXI-IOPMP Hardware Permission Checking Engine (Verilator)
run_test "Protego AXI-IOPMP" "." "run_protego.sh"

# 2. CHERIoT-Ibex 33-bit Capability Processor Pipeline (Verilator)
run_test "CHERIoT-Ibex" "." "run_cheriot.sh"

# 3. D-RI5CY Pipeline Dynamic Information Flow Tracking (RTL & Yosys)
run_test "D-RI5CY" "." "run_d_ri5cy.sh"

# 4. CellIFT Automated RTL Taint Analysis (Yosys Pass)
run_test "CellIFT" "." "run_cellift.sh"

# 5. Servas! RISC-V Authenticryption Shield (CVA6 Patches)
run_test "Servas!" "." "run_servas.sh"

# 6. SPEAR-V Hardware Enclave (Word-Level AuthEnc)
run_test "SPEAR-V" "." "run_spearv.sh"

# 7. Raft Hardware DIFT RoCC Coprocessor
run_test "Raft DIFT Coprocessor" "." "run_raft.sh"

# 8. JARVIS DFS & Dynamic Side-Channel Countermeasures
run_test "JARVIS Side-Channel Actuator" "." "run_jarvis.sh"

# 9. Donky Domain Keys Memory Isolation (CVA6)
run_test "Donky Domain Keys" "." "run_donky.sh"

# 10. HDFI Hardware-assisted Data-Flow Isolation (Rocket)
run_test "HDFI Tagged Memory" "." "run_hdfi.sh"

# 11. OpenTitan Silicon Root-of-Trust (Dual-Core Lockstep Ibex & PRINCE Scrambler)
run_test "OpenTitan Silicon RoT" "." "run_opentitan.sh"

# 12. PULP Cheshire Secure Subsystem & Hardware RoT (CVA6)
run_test "PULP Cheshire Secure Subsystem" "." "run_cheshire.sh"

# 13. FTR-SE PUF-Anchored Hardware Security Engine (Ariane/CVA6)
run_test "FTR-SE Security Engine" "." "run_ftr_se.sh"

# 14. Caliptra Hardware Root-of-Trust (CHIPS Alliance)
run_test "Caliptra RoT Subsystem" "." "run_caliptra.sh"

echo ""
echo "======================================================================"
echo "  Verification Summary: $PASSED_COUNT / $TOTAL_COUNT targets PASSED!"
echo "======================================================================"
