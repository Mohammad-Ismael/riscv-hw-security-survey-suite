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
run=$(mktemp -d "${TMPDIR:-/tmp}/protego.XXXXXXXX")
echo "Run directory: $run"
mkdir -p "$run/repositories" "$run/benchmarks_1to1"
bench="$run/benchmarks_1to1/protego"
mkdir "$bench"
(cd "$here" && tar cf - *.sv *.sh */*.sh design_compiler/*.sv design_compiler/*.tcl) | tar xf - -C "$bench"
rtl="$run/repositories/protego-axi-iopmp"
git clone --quiet --no-checkout https://github.com/pulp-platform/axi-io-pmp.git "$rtl"
(
  cd "$rtl"
  git checkout -q --detach 900c65616cbe0519d636444df3493bcfa5e74ef8
  git submodule update --init src/axi src/common_cells src/register_interface
  git rev-parse HEAD
  git submodule status
  git diff --quiet HEAD -- src
)
cd "$bench"
if [[ $mode == all || $mode == verilator ]]; then
  bash verilator/run_verilator.sh >verilator/build.log 2>&1 || { tail -40 verilator/build.log; exit 1; }
  cat verilator/verilator_sim.log
  grep -Fq '[VERDICT] PASS: 6 directed Protego groups' verilator/verilator_sim.log
fi
if [[ $mode == all || $mode == yosys ]]; then
  bash yosys/run_yosys.sh
fi
(cd "$rtl" && git diff --quiet HEAD -- src)
echo "Outputs: $bench"
