#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
OT_DIR="$(cd "$here/../../../repositories/opentitan" && pwd)"
source "$here/../check_revision.sh"
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
cd "$OT_DIR"
verilator --version
verilator --binary --timing -j 3 --top-module tb -Wno-fatal --timescale 1ns/1ps \
  --Mdir "$here/build" -f "$here/inputs.f" "$here/tb.sv"
"$here/build/Vtb"
