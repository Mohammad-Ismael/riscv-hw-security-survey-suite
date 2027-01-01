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
need python3
if [[ $mode == all || $mode == verilator ]]; then
  need verilator; need g++; need make; verilator --version
fi
if [[ $mode == all || $mode == yosys ]]; then
  need yosys; yosys -V
  yosys -Q -m slang -p 'help read_slang' | grep 'read_slang' >/dev/null
fi
run=$(mktemp -d "${TMPDIR:-/tmp}/cheriot.XXXXXXXX")
echo "Run directory: $run"
mkdir -p "$run/repositories" "$run/benchmarks_1to1"
bench="$run/benchmarks_1to1/cheriot_ibex"
mkdir "$bench"
(cd "$here" && tar cf - verify.py *.sv *.sh */*.sh design_compiler/*.sv design_compiler/*.tcl) | tar xf - -C "$bench"
rtl="$run/repositories/cheriot-ibex"
git clone --quiet --no-checkout https://github.com/microsoft/cheriot-ibex.git "$rtl"
(cd "$rtl" && git checkout -q --detach 7263188db616b0a78ac786a775e355bcf507f3ec)
cd "$bench"
bash check_revision.sh "$rtl"
if [[ $mode == all || $mode == verilator ]]; then
  bash verilator/run_verilator.sh >verilator/build.log 2>&1 || { tail -40 verilator/build.log; exit 1; }
  cat verilator/verilator_sim.log
  grep -Fq '[VERDICT] PASS: 5 directed groups including paired T3 controls' verilator/verilator_sim.log
fi
if [[ $mode == all || $mode == yosys ]]; then
  bash yosys/run_yosys.sh
fi
bash check_revision.sh "$rtl"
if [[ $mode != setup ]]; then python3 verify.py "$mode"; fi
echo "Outputs: $bench"
