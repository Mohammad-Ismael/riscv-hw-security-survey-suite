#!/usr/bin/env bash
set -euo pipefail
mode=${1:-all}
case "$mode" in all|setup|verilator|yosys) ;; *) echo 'Use all, setup, verilator or yosys' >&2; exit 2;; esac
here=$(cd "$(dirname "$0")" && pwd)
root=$(mktemp -d "$HOME/spearv.XXXXXXXX")
echo "Run directory: $root"
bench="$root/benchmarks_1to1/spearv"
mkdir -p "$bench" "$root/repositories"
(cd "$here" && tar cf - *.sv *.sh */*.sh design_compiler/*.tcl) | tar xf - -C "$bench"
fetch() (
  git init -q "$1"
  cd "$1"
  git remote add origin https://github.com/davidschrammel/cva6.git
  git fetch --depth=1 origin "$2"
  git checkout -q --detach "$2"
  git -c url.https://github.com/.insteadOf=git@github.com: submodule update --init --recursive -- src
  test "$(git rev-parse HEAD)" = "$2"
  git diff --quiet HEAD -- src include Flist.ariane
  git submodule status --recursive -- src > "$root/$1.txt"
  if grep -E '^[-+U]' "$root/$1.txt"; then exit 1; fi
)
cd "$root/repositories"
mkdir -p spearv/repo
cd spearv/repo
fetch cva6_https 19eaf312051db59453a0b30df04504cfab820ba3
fetch cva6_baseline 7760227f887c59a2ae1b89e70fb20582a2d5c5b3
cd "$bench"
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
if [[ $mode == all || $mode == yosys ]]; then
  yosys -V
  bash yosys/run_yosys.sh > yosys/console.log 2>&1 || { tail -20 yosys/console.log; exit 1; }
fi
if [[ $mode == all || $mode == verilator ]]; then
  ulimit -c 0
  rc=0
  bash verilator/run_verilator.sh > verilator/run.log 2>&1 || rc=$?
  tail -10 verilator/run.log
  if [[ $rc == 0 ]]; then echo 'Unexpected strict success'; exit 1; fi
  grep -Fxq 'cases=63 errors=6 timeouts=6' verilator/verilator_sim.log
  grep -Fq 'SPEAR-V checks failed' verilator/run.log
  echo 'Strict test failed. Check the full results with verify.py.'
fi
echo "Outputs: $bench"
