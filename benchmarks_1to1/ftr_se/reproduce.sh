#!/usr/bin/env bash
set -euo pipefail
mode=${1:-all}
case "$mode" in setup|original|extended|verilator|yosys|all) ;; *) echo 'Use setup, original, extended, verilator, yosys or all' >&2; exit 2;; esac
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
here=$(cd "$(dirname "$0")" && pwd)
root=$(mktemp -d "$HOME/ftr_se.XXXXXXXX")
echo "Run directory: $root"
bench="$root/benchmarks_1to1/ftr_se"
repo="$root/repositories/ftr_se/repo"
mkdir -p "$bench" "$repo"
(cd "$here" && tar cf - *.sv */*.sh design_compiler/*.tcl) | tar xf - -C "$bench"
cd "$repo"
rev=18fe8b261c6591db9b5fd179e0d46d8594ec98ae
git init -q
git remote add origin https://github.com/mashahedurrahman/Security-Engine.git
git fetch --depth=1 origin "$rev"
git checkout -q --detach "$rev"
test "$(git rev-parse HEAD)" = "$rev"
git diff --quiet HEAD -- PUF_final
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
if [[ $mode == original || $mode == verilator || $mode == all ]]; then
  verilator --version
  run_step verilator/run_verilator.sh verilator/run.log
fi
if [[ $mode == extended || $mode == verilator || $mode == all ]]; then
  run_step verilator/run_extended.sh verilator/extended_build.log
fi
if [[ $mode == all ]]; then
  # Compare an explicit low-byte connection in a separate copy only.
  mkdir -p "$root/slice/repositories/ftr_se/repo" "$root/slice/benchmarks_1to1/ftr_se"
  cp -R "$repo/PUF_final" "$root/slice/repositories/ftr_se/repo/"
  wrapper="$root/slice/repositories/ftr_se/repo/PUF_final/PUF_wrapper.v"
  sed -i 's/\.Challenge_Seed(Challenge_Seed)/.Challenge_Seed(Challenge_Seed[24:31])/' "$wrapper"
  grep -Fq '.Challenge_Seed(Challenge_Seed[24:31])' "$wrapper"
  (cd "$here" && tar cf - *.sv verilator/*.sh yosys/*.sh) | tar xf - -C "$root/slice/benchmarks_1to1/ftr_se"
  cd "$root/slice/benchmarks_1to1/ftr_se"
  run_step yosys/run_yosys.sh yosys/console.log
  run_step verilator/run_extended.sh verilator/extended_build.log
fi
echo "Outputs: $bench"
