#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
root="$(cd ../../../repositories/caliptra/repo && pwd)"
sed -E "s|/home/[^+ ]*/repositories/caliptra/repo/|$root/|g" archive/inputs.f > inputs.f
verilator --version
verilator --binary --timing -j 3 --top-module tb -Wno-fatal --timescale 1ns/1ps -f inputs.f tb.sv
./obj_dir/Vtb
