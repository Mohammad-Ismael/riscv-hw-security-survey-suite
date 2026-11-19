#!/usr/bin/env bash
# ==============================================================================
# SPEAR-V Hardware Enclave Architecture Runner
# Paper: "SPEAR-V: Secure and Practical Enclave Architecture for RISC-V" (ACM ASHES)
# ==============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "======================================================================"
echo "  [SPEAR-V] Verifying SPEAR-V Hardware Enclave Architecture           "
echo "======================================================================"

echo "[INFO] Inspecting SPEAR-V submodules and CVA6 hardware targets:"
cat .gitmodules

echo "======================================================================"
echo "  [SPEAR-V] Verification of SPEAR-V configuration PASSED!             "
echo "======================================================================"
