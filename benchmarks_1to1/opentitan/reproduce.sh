#!/usr/bin/env bash
set -euo pipefail
mode=${1:-all}
case "$mode" in
  all|setup|ibex|dpe|verilator|yosys) ;;
  *) echo "Usage: bash reproduce.sh [setup|ibex|dpe|verilator|yosys|all]" >&2; exit 2 ;;
esac
here=$(cd "$(dirname "$0")" && pwd)
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
need() { command -v "$1" >/dev/null || { echo "Missing $1. See LINUX.md" >&2; exit 1; }; }
need git
if [[ $mode != setup && $mode != yosys ]]; then
  need verilator; need g++; need make; verilator --version
fi
if [[ $mode == all || $mode == yosys ]]; then
  need yosys; yosys -V
  yosys -Q -m slang -p 'help read_slang' | grep 'read_slang' >/dev/null
fi
run=$(mktemp -d "${TMPDIR:-/tmp}/opentitan.XXXXXXXX")
echo "Run directory: $run"
mkdir -p "$run/repositories" "$run/benchmarks_1to1"
bench="$run/benchmarks_1to1/opentitan"
mkdir "$bench"
(cd "$here" && tar cf - *.sv *.sh */*.sh dpe/inputs.f dpe/tb.sv) | tar xf - -C "$bench"
OT_DIR="$run/repositories/opentitan"
revision=269ce1b32e36d617ccc62d9e7a71494f6f8fb52b
git init -q "$OT_DIR"
(
  cd "$OT_DIR"
  git remote add origin https://github.com/lowRISC/opentitan.git
  git fetch --depth=1 origin "$revision"
  git checkout -q --detach "$revision"
  git rev-parse HEAD
)
cd "$bench"
source check_revision.sh
for task in ibex dpe; do
  [[ $mode == all || $mode == verilator || $mode == "$task" ]] || continue
  dir=$task
  if [[ $task == ibex ]]; then dir=verilator; fi
  log="$dir/run.log"
  bash "$dir/run_verilator.sh" >"$log" 2>&1 || { tail -40 "$log"; exit 1; }
  grep -E '^(PASS |case=)' "$log"
done
if [[ $mode == all || $mode == yosys ]]; then
  bash yosys/run_yosys.sh >yosys/console.log 2>&1 || { tail -30 yosys/console.log; exit 1; }
  tail -35 yosys/yosys.log
fi
source check_revision.sh
echo "Outputs: $bench"
