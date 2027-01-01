#!/usr/bin/env bash
set -euo pipefail
mode=${1:-all}
case "$mode" in setup|original|extended|verilator|yosys|all) ;; *) echo "Choose setup, original, extended, verilator, yosys or all"; exit 2;; esac
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
here=$(cd "$(dirname "$0")" && pwd)
run=$(mktemp -d "$HOME/dasics.XXXXXXXX")
echo "Run directory: $run"
repo=$run/repositories/dasics/repo
out=$run/benchmarks_1to1/dasics
mkdir -p "$out"
cd "$here"
git ls-files -z -- generate.sh tb.sv tb_extended.sv verilator/*.sh yosys/*.sh vcs/*.sh design_compiler/*.sh design_compiler/*.tcl | tar --null -T - -cf - | tar xf - -C "$out"
git clone -q https://github.com/DASICS-ICT/NutShell-DASICS.git "$repo"
cd "$repo"
git checkout -q --detach edea2d355a299afc0c99fbbf86b2ad9ea72a0fec
git submodule update --init difftest
git rev-parse HEAD
git submodule status
test -z "$(git status --porcelain --ignore-submodules=none)"
cd "$out"
bash generate.sh >generate.log 2>&1 || { tail -20 generate.log; exit 1; }
echo '34179baab60e1d29cf1aba7081e46db7d26e1c5333a9e0ef97b878ba0212a1f8  build/dut.v' | sha256sum -c -
case "$mode" in original|extended|verilator|all) verilator --version;; esac
case "$mode" in original|verilator|all) timeout 600 bash verilator/run_verilator.sh;; esac
case "$mode" in extended|verilator|all) timeout 600 bash verilator/run_extended.sh;; esac
case "$mode" in yosys|all)
  yosys -V
  timeout 600 bash yosys/run_yosys.sh
  grep -E '^ +19130 cells$' yosys/yosys.log
  grep -q 'End of script' yosys/yosys.log;;
esac
echo "Outputs: $out"
