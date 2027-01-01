#!/usr/bin/env bash
set -euo pipefail
mode=${1:-all}
case "$mode" in setup|original|extended|verilator|yosys|all) ;; *) echo 'Use setup, original, extended, verilator, yosys or all' >&2; exit 2;; esac
here=$(cd "$(dirname "$0")" && pwd)
root=$(mktemp -d "$HOME/chericrypt.XXXXXXXX")
echo "Run directory: $root"
bench="$root/benchmarks_1to1/cheri-crypt"
repo="$root/repositories/cheri-crypt/repo"
mkdir -p "$bench" "$repo"
(cd "$here" && tar cf - *.sv *.sh *.scala prepare.py program.py */*.sh design_compiler/*.tcl) | tar xf - -C "$bench"
cd "$repo"
rev=b8beb12bfcac0d1da16df26b84e8e6e7cacbab73
git init -q
git remote add origin https://github.com/cap-tee/cheri-crypt.git
git fetch --depth=1 origin "$rev"
git checkout -q --detach "$rev"
git diff --quiet HEAD -- proteus
cd "$bench"
java -version 2>&1 | grep 'version "1.8' || { echo 'Select Java 8. See LINUX.md'; exit 1; }
run_step() {
  echo "Starting $1"
  bash "$1" > "$2" 2>&1 || { tail -20 "$2"; exit 1; }
  tail -3 "$2"
}
run_step generate.sh generate.log
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
if [[ $mode == original || $mode == verilator || $mode == all ]]; then
  verilator --version
  run_step verilator/run_verilator.sh verilator/run.log
fi
if [[ $mode == extended || $mode == verilator || $mode == all ]]; then
  run_step verilator/run_extended.sh verilator/extended_run.log
fi
if [[ $mode == yosys || $mode == all ]]; then
  yosys -V
  run_step yosys/run_yosys.sh yosys/console.log
fi
echo "Outputs: $bench"
