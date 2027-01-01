#!/usr/bin/env bash
set -euo pipefail
mode=${1:-all}
case "$mode" in all|setup|verilator|yosys) ;; *) echo 'Use all, setup, verilator or yosys' >&2; exit 2;; esac
here=$(cd "$(dirname "$0")" && pwd)
root=$(mktemp -d "$HOME/jarvis.XXXXXXXX")
echo "Run directory: $root"
bench="$root/benchmarks_1to1/jarvis"
mkdir -p "$bench" "$root/repositories"
(cd "$here" && tar cf - *.sv *.py *.sh */*.sh vcs/*.sv) | tar xf - -C "$bench"
rev=76f90293958ad85afbd7c261ed45bcc99e8add7e
cd "$root/repositories"
git init -q JARVIS
cd JARVIS
git remote add origin https://github.com/hardware-fab/JARVIS.git
git fetch --depth=1 origin "$rev"
git checkout -q --detach "$rev"
test "$(git rev-parse HEAD)" = "$rev"
git diff --quiet HEAD -- hardware_flow
echo "f2d15fabc63892aa869ef1ddd6f9b6173b37bb7ef509acf4220ba04fa2f69969  hardware_flow/hdl_src/netlist/jarvisTop_synth.v" | sha256sum -c -
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
cd "$bench"
if [[ $mode == all || $mode == yosys ]]; then
  yosys -V
  bash yosys/run_yosys.sh > yosys/console.log 2>&1 || { tail -25 yosys/console.log; exit 1; }
  python3 count_resources.py | tee counts.txt
fi
if [[ $mode == all || $mode == verilator ]]; then
  timeout 30m bash verilator/run_verilator.sh > verilator/run.log 2>&1 || { tail -20 verilator/run.log; exit 1; }
  grep '^PASS' verilator/run.log
fi
echo "Outputs: $bench"
