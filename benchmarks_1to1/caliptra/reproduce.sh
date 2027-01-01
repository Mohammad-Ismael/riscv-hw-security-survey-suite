#!/usr/bin/env bash
set -euo pipefail
mode=${1:-all}
case "$mode" in setup|sha|vault|verilator|yosys|all) ;; *) echo 'Use setup, sha, vault, verilator, yosys or all' >&2; exit 2;; esac
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
here=$(cd "$(dirname "$0")" && pwd)
root=$(mktemp -d "$HOME/caliptra.XXXXXXXX")
echo "Run directory: $root"
bench="$root/benchmarks_1to1/caliptra"
repo="$root/repositories/caliptra/repo"
mkdir -p "$bench" "$repo"
(cd "$here" && tar cf - *.sv */*.sh keyvault/tb.sv keyvault/archive/inputs.f design_compiler/*.tcl) | tar xf - -C "$bench"
cd "$repo"
rev=39751d4d724f86aab9af0b4862348659121c920d
git init -q
git remote add origin https://github.com/chipsalliance/caliptra-rtl.git
git fetch --depth=1 origin "$rev"
git checkout -q --detach "$rev"
test "$(git rev-parse HEAD)" = "$rev"
git diff --quiet HEAD -- src
cd "$bench"
run_step() {
  echo "Starting $1"
  bash "$1" > "$2" 2>&1 || { tail -20 "$2"; exit 1; }
  tail -6 "$2"
}
if [[ $mode == yosys || $mode == all ]]; then
  yosys -V
  run_step yosys/run_yosys.sh yosys/console.log
fi
if [[ $mode == sha || $mode == verilator || $mode == all ]]; then
  verilator --version
  run_step verilator/run_verilator.sh verilator/run.log
fi
if [[ $mode == vault || $mode == verilator || $mode == all ]]; then
  run_step keyvault/run_verilator.sh keyvault/run.log
fi
echo "Outputs: $bench"
