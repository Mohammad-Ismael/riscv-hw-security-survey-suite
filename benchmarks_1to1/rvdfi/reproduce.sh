#!/usr/bin/env bash
set -euo pipefail
mode=${1:-all}
case "$mode" in setup|original|extended|verilator|yosys|all) ;; *) echo "Choose setup, original, extended, verilator, yosys or all"; exit 2;; esac
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
here=$(cd "$(dirname "$0")" && pwd)
run=$(mktemp -d "$HOME/rvdfi.XXXXXXXX")
echo "Run directory: $run"
repo=$run/repositories/rvdfi/repo
out=$run/benchmarks_1to1/rvdfi
mkdir -p "$out"
cd "$here"
git ls-files -z -- generate.sh tb.sv tb_extended.sv verilator/*.sh yosys/*.sh vcs/*.sh design_compiler/*.sh design_compiler/*.tcl | tar --null -T - -cf - | tar xf - -C "$out"
git clone -q https://github.com/flwave/RVDFI.git "$repo"
cd "$repo"
git checkout -q --detach e09324d074b288428a4d150b937f7d0b73d7d08e
git rev-parse HEAD
test -z "$(git status --porcelain --ignore-submodules=none)"
export JDK17=${JDK17:-/usr/lib/jvm/java-17-openjdk-amd64}
"$JDK17/bin/java" -version
cd "$out"
rc=0
bash generate.sh >generate.log 2>&1 || { tail -20 generate.log; exit 1; }
echo 'cab05c2268d2d236012715e3657c4bfb69ef9670347350eab61462f4b1a59b9d  build/dut.v' | sha256sum -c -
case "$mode" in original|extended|verilator|all) verilator --version;; esac
case "$mode" in original|verilator|all) timeout 600 bash verilator/run_verilator.sh;; esac
case "$mode" in extended|verilator|all) timeout 600 bash verilator/run_extended.sh || rc=$?; echo "$rc" > extended.status;; esac
case "$mode" in yosys|all)
  yosys -V
  timeout 600 bash yosys/run_yosys.sh
  grep -E '^ +21283 cells$' yosys/yosys.log
  grep -q 'End of script' yosys/yosys.log;;
esac
echo "Outputs: $out"
if (( rc )); then
  echo "Extended test failed (exit $rc). Inspect verilator/extended.log and run verify.py for the archived comparison." >&2
  exit "$rc"
fi
