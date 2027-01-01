#!/usr/bin/env bash
set -euo pipefail
mode=${1:-all}
case "$mode" in setup|pmp|verilator|yosys|all) ;; *) echo 'Use setup, pmp, verilator, yosys or all' >&2; exit 2;; esac
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
here=$(cd "$(dirname "$0")" && pwd)
root=$(mktemp -d "$HOME/cheshire.XXXXXXXX")
echo "Run directory: $root"
bench="$root/benchmarks_1to1/cheshire"
repo="$root/repositories/cheshire/repo"
mkdir -p "$bench" "$repo"
(cd "$here" && tar cf - *.sv */*.sh */*.sv pmp/inputs.f design_compiler/*.py design_compiler/*.tcl) | tar xf - -C "$bench"
cd "$repo"
rev=6c6dd5e834347f72c7be31cd6c41021ec293c5b9
git init -q
git remote add origin https://github.com/pulp-platform/cheshire.git
git fetch --depth=1 origin "$rev"
git checkout -q --detach "$rev"
test "$(git rev-parse HEAD)" = "$rev"
bender --version
bender checkout
git diff --quiet HEAD -- .
bender script flist-plus -t rtl -t synthesis -t verilator -t cva6 -t cv64a6_imafdchsclic_sv39_wb > flist_rtl.f
cd "$bench"
run_step() {
  echo "Starting $1"
  bash "$1" > "$2" 2>&1 || { tail -20 "$2"; exit 1; }
  tail -5 "$2"
}
if [[ $mode == pmp || $mode == verilator || $mode == all ]]; then
  verilator --version
  run_step pmp/run_verilator.sh pmp/run.log
fi
if [[ $mode == yosys || $mode == all ]]; then
  yosys -V
  run_step yosys/run_yosys.sh yosys/console.log
fi
if [[ $mode == verilator || $mode == all ]]; then
  run_step verilator/run_verilator.sh verilator/run.log
fi
echo "Outputs: $bench"
