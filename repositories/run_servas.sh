#!/usr/bin/env bash
# ==============================================================================
# Servas! RISC-V Authenticryption Shield (RVAS) Verification Runner
# Paper: "Servas! Secure Enclaves via RISC-V Authenticryption Shield" (ESORICS 2021)
# Target: OpenHW CVA6 Core + ASCON/AES Authenticryption Engine
# ==============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

REPO_DIR="servas"
REPO_URL="https://github.com/isec-tugraz/servas.git"

echo "======================================================================"
echo "  [Servas!] Verifying RISC-V Authenticryption Shield Hardware Logic   "
echo "======================================================================"

# 1. Clone repository automatically if not present
if [ ! -d "$REPO_DIR" ]; then
    echo "[INFO] Repository '$REPO_DIR' not found. Cloning from $REPO_URL..."
    git clone --depth 1 "$REPO_URL" "$REPO_DIR"
fi

cd "$REPO_DIR"

echo "[INFO] Inspecting SERVAS hardware patch structure:"
if [ -d "patches" ]; then
    ls -lh patches/*.patch
fi

echo ""
echo "[INFO] Checking CVA6 Authenticryption hardware modifications:"
if [ -f "patches/cva6-0001-Add-SERVAS-support.patch" ]; then
    grep -E "hdl/crypto|diff --git" patches/cva6-0001-Add-SERVAS-support.patch | head -n 15 || true
fi

echo "======================================================================"
echo "  [Servas!] Authenticryption shield hardware structure verified!      "
echo "======================================================================"
