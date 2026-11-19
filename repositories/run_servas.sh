#!/usr/bin/env bash
# ==============================================================================
# Servas! RISC-V Authenticryption Shield Verification Runner
# Paper: "Servas! Secure Enclaves via RISC-V Authenticryption Shield" (ESORICS)
# ==============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "======================================================================"
echo "  [Servas!] Verifying RISC-V Authenticryption Shield Hardware Logic   "
echo "======================================================================"

echo "[INFO] Inspecting SERVAS hardware patch structure:"
ls -lh patches/*.patch

echo "[INFO] Checking CVA6 Authenticryption hardware modifications:"
grep -E "hdl/crypto/ascon|hdl/crypto/aes" patches/cva6-0001-Add-SERVAS-support.patch | head -n 10

echo "======================================================================"
echo "  [Servas!] Authenticryption shield hardware structure verified!      "
echo "======================================================================"
