#!/usr/bin/env bash
set -euo pipefail
mode=${1:-all}
case "$mode" in setup|original|extended|verilator|yosys|all) ;; *) echo 'Use setup, original, extended, verilator, yosys or all' >&2; exit 2;; esac
here=$(cd "$(dirname "$0")" && pwd)
root=$(mktemp -d "$HOME/hdfi.XXXXXXXX")
echo "Run directory: $root"
bench="$root/benchmarks_1to1/hdfi"
repo="$root/repositories/hdfi/repo"
mkdir -p "$bench" "$repo"
(cd "$here" && tar cf - *.sv *.sh ports.py */*.sh design_compiler/*.tcl) | tar xf - -C "$bench"
cd "$repo"
rev=b917c9e245ad1121549b300d9cb548d926a9cdeb
git init -q
git remote add origin https://github.com/sslab-gatech/hdfi.git
git fetch --depth=1 origin "$rev"
git checkout -q --detach "$rev"
git diff --quiet HEAD -- chip
cd "$bench"
java -version 2>&1 | grep 'version "1.8' || { echo 'Select Java 8. See LINUX.md'; exit 1; }
bash generate.sh > generate.log 2>&1 || { tail -20 generate.log; exit 1; }
echo '194f07dff0c2f85555e3a77c4c7f4224af855c1ce7d14060fd9eb975eb7c80b3  build/dut.v' | sha256sum -c -
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
if [[ $mode == yosys || $mode == all ]]; then
  yosys -V
  bash yosys/run_yosys.sh
  grep ' cells$' yosys/yosys.log | tail -1
fi
ulimit -c 0
strict() {
  local rc=0
  bash "verilator/$1" >"verilator/$2.console" 2>&1 || rc=$?
  tail -6 "verilator/$2.console"
  [[ $rc != 0 ]] && grep -Fq "$3" "verilator/$2.log" && grep -Fq "$4" "verilator/$2.log" || exit 1
  echo "Reproduced strict enforcement failure in $2"
}
if [[ $mode == original || $mode == verilator || $mode == all ]]; then
  strict run_verilator.sh sim 'DETECTION PASS 4/4' 'Mismatch enforcement failed 2/2'
fi
if [[ $mode == extended || $mode == verilator || $mode == all ]]; then
  strict run_extended.sh extended 'controls=186 mismatches=186 trapped=0 committed=186 enforcement_failures=186' 'mismatch enforcement'
fi
echo "Outputs: $bench"
