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
run=$(mktemp -d "${TMPDIR:-/tmp}/dri5cy.XXXXXXXX")
echo "Run directory: $run"
mkdir -p "$run/repositories" "$run/benchmarks_1to1"
bench="$run/benchmarks_1to1/d_ri5cy"
mkdir "$bench"
(cd "$here" && tar cf - *.sv *.sh */*.sh design_compiler/*.tcl) | tar xf - -C "$bench"
rtl="$run/repositories/d-ri5cy"
git clone --quiet --no-checkout https://github.com/sld-columbia/riscv-dift.git "$rtl"
(cd "$rtl" && git checkout -q --detach 9c5e037716713c77beb9b4bbc3cac693bfa55c71)
cd "$bench"
(cd "$rtl" && git rev-parse HEAD && git diff --quiet HEAD -- pulpino)
if [[ $mode == all || $mode == verilator ]]; then
  ulimit -c 0
  rc=0
  log=verilator/run.log
  bash verilator/run_verilator.sh >"$log" 2>&1 || rc=$?
  tail -38 "$log"
  if [[ $rc == 0 ]] || ! grep -Fxq '[SUMMARY] 32 propagation checks, 17 permitted controls, 15 traps, 15 failed denials' "$log" || ! grep -Fq 'Denied target received writes' "$log"; then
    echo "Unexpected simulation outcome. Review $log" >&2
    exit 1
  fi
  echo 'Reproduced the failed denial assertion. Suppression FAILED in 15 trials.'
fi
if [[ $mode == all || $mode == yosys ]]; then
  bash yosys/run_yosys.sh
fi
(cd "$rtl" && git rev-parse HEAD && git diff --quiet HEAD -- pulpino)
echo "Outputs: $bench"
