#!/usr/bin/env bash
# ==============================================================================
# Environment Setup & Dependency Installer for Hardware Security Survey
# Survey: "Hardware-Assisted Sensitive Data Protection in Open-Source RISC-V Edge Processors"
# Target Journal: IEEE Internet of Things Journal
# Authors: Ayman Hroub and Mohammad Ismael
# ==============================================================================

set -e

echo "======================================================================"
echo "  Hardware Verification Environment Setup (Verilator, Yosys, EDA)    "
echo "======================================================================"
echo "Detected OS: $(uname -s) $(uname -m)"

# 1. Verify OS environment (Linux / WSL required for EDA synthesis & compilation)
if [[ "$(uname -s)" != "Linux" ]]; then
    echo "[ERROR] This setup script requires Linux (Ubuntu/Debian) or Windows Subsystem for Linux (WSL2)."
    echo "[HINT] On Windows, open PowerShell and type: wsl"
    echo "       Then navigate to this directory and run: ./setup_environment.sh"
    exit 1
fi

echo "[INFO] Running on Linux/WSL environment. Checking prerequisites..."

# 2. Package Manager Check
if command -v apt-get >/dev/null 2>&1; then
    echo "[INFO] Debian/Ubuntu detected. Installing core EDA and build packages..."
    SUDO_CMD=""
    if [ "$EUID" -ne 0 ]; then
        if command -v sudo >/dev/null 2>&1; then
            SUDO_CMD="sudo"
        else
            echo "[WARNING] Not running as root and sudo not found. Attempting user install..."
        fi
    fi
    
    $SUDO_CMD apt-get update
    $SUDO_CMD apt-get install -y \
        build-essential \
        verilator \
        yosys \
        python3 \
        python3-pip \
        git \
        cmake \
        autoconf \
        flex \
        bison \
        libelf-dev \
        srecord \
        libfl-dev \
        libgoogle-perftools-dev \
        zlib1g-dev

    echo "[INFO] Installing Python-based EDA orchestrators (FuseSoC, Edalize)..."
    pip3 install --break-system-packages fusesoc edalize || pip3 install fusesoc edalize || true

elif command -v dnf >/dev/null 2>&1; then
    echo "[INFO] Fedora/RHEL detected. Installing core packages..."
    sudo dnf install -y verilator yosys make gcc-c++ python3 python3-pip git cmake elfutils-libelf-devel srecord
    pip3 install fusesoc edalize
elif command -v pacman >/dev/null 2>&1; then
    echo "[INFO] Arch Linux detected. Installing core packages..."
    sudo pacman -S --noconfirm verilator yosys base-devel python python-pip git cmake libelf srecord
    pip3 install fusesoc edalize
else
    echo "[WARNING] Unknown package manager. Please ensure Verilator, Yosys, and FuseSoC are installed manually."
fi

# 3. Validation
echo ""
echo "======================================================================"
echo "  Installed Toolchain Versions:                                      "
echo "======================================================================"
echo "Verilator: $(verilator --version 2>/dev/null || echo 'NOT FOUND')"
echo "Yosys:     $(yosys --version 2>/dev/null | head -n 1 || echo 'NOT FOUND')"
echo "G++:       $(g++ --version 2>/dev/null | head -n 1 || echo 'NOT FOUND')"
echo "Python3:   $(python3 --version 2>/dev/null || echo 'NOT FOUND')"
echo "FuseSoC:   $(fusesoc --version 2>/dev/null || echo 'NOT FOUND (Check ~/.local/bin in PATH)')"
echo "======================================================================"
echo "[SUCCESS] Environment setup complete! You can now run: ./run_all_simulations.sh"
echo "======================================================================"
