#!/usr/bin/env bash
set -euo pipefail
mode=${1:-all}
case "$mode" in setup|original|extended|verilator|yosys|all) ;; *) echo "Choose setup, original, extended, verilator, yosys or all"; exit 2;; esac
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
here=$(cd "$(dirname "$0")" && pwd)
run=$(mktemp -d "$HOME/raft.XXXXXXXX")
echo "Run directory: $run"
repo=$run/repositories/raft/repo
out=$run/benchmarks_1to1/raft
mkdir -p "$out"
cd "$here"
git ls-files -z -- generate.sh tb.sv tb_extended.sv verilator/*.sh yosys/*.sh vcs/*.sh design_compiler/*.sh design_compiler/*.tcl | tar --null -T - -cf - | tar xf - -C "$out"
git clone -q https://github.com/Compass-All/Raft.git "$repo"
cd "$repo"
git checkout -q --detach 41b367f6b096e98bfcdcaab19b1f4c43b23c29ff
git rev-parse HEAD
test -z "$(git status --porcelain --ignore-submodules=none)"
export JDK17=${JDK17:-/usr/lib/jvm/java-17-openjdk-amd64}
"$JDK17/bin/java" -version
cd "$out"
bash generate.sh >generate.log 2>&1 || { tail -20 generate.log; exit 1; }
echo '8880dc5b5005e1008274e0fcdbffda8fb396be5b1fd2d5e7cb68dcf752dae553  build/dut.v' | sha256sum -c -
case "$mode" in original|extended|verilator|all) verilator --version;; esac
case "$mode" in original|verilator|all) timeout 600 bash verilator/run_verilator.sh;; esac
case "$mode" in extended|verilator|all) timeout 600 bash verilator/run_extended.sh;; esac
case "$mode" in yosys|all)
  yosys -V
  timeout 600 bash yosys/run_yosys.sh
  grep -E '^ +303 cells$' yosys/yosys.log
  grep -q 'End of script' yosys/yosys.log;;
esac
echo "Outputs: $out"
