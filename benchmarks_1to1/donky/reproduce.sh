#!/usr/bin/env bash
set -euo pipefail
mode=${1:-all}
case "$mode" in
  all|setup|verilator|yosys) ;;
  *) echo "Usage: bash reproduce.sh [setup|verilator|yosys|all]" >&2; exit 2 ;;
esac
here=$(cd "$(dirname "$0")" && pwd)
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
need() { command -v "$1" >/dev/null || { echo "Missing $1. See LINUX.md" >&2; exit 1; }; }
need git
if [[ $mode == all || $mode == verilator ]]; then
  need verilator; need g++; need make; verilator --version
fi
if [[ $mode == all || $mode == yosys ]]; then
  need yosys; yosys -V
  yosys -Q -m slang -p 'help read_slang' | grep 'read_slang' >/dev/null
fi
run=$(mktemp -d "${TMPDIR:-/tmp}/donky.XXXXXXXX")
echo "Run directory: $run"
mkdir -p "$run/repositories" "$run/benchmarks_1to1"
bench="$run/benchmarks_1to1/donky"
mkdir "$bench"
(cd "$here" && tar cf - *.sv *.sh */*.sh verilator/*.sv design_compiler/*.sv design_compiler/*.tcl) | tar xf - -C "$bench"
rtl="$run/repositories/Donky"
git clone --quiet --no-checkout https://github.com/IAIK/Donky.git "$rtl"
(
  cd "$rtl"
  git checkout -q --detach d97ca2ab2d80437af023c92542ae0ff3657bfc12
  git config submodule.cva6.url https://github.com/davidschrammel/cva6.git
  git submodule update --init cva6
  cd cva6
  test "$(git rev-parse HEAD)" = fa398218e7bb6cf95cbc7fc4d38680822a4550da
  git submodule update --init src/axi src/common_cells src/fpga-support src/fpu src/riscv-dbg src/tech_cells_generic
  cd src/fpu
  git submodule update --init
)
cd "$bench"
if [[ $mode == all || $mode == verilator ]]; then
  bash verilator/run_verilator.sh >verilator/build.log 2>&1 || { tail -40 verilator/build.log; exit 1; }
  cat verilator/verilator_sim.log
  grep -Fq '[VERDICT] PASS: 5 directed Donky cases' verilator/verilator_sim.log
fi
if [[ $mode == all || $mode == yosys ]]; then
  bash yosys/run_yosys.sh
fi
(cd "$rtl/cva6" && git diff --quiet HEAD -- src include)
echo "Outputs: $bench"
