#!/usr/bin/env bash
set -euo pipefail
mode=${1:-all}
case "$mode" in
  all|setup|upstream|adjusted|yosys) ;;
  *) echo "Usage: bash reproduce.sh [setup|upstream|adjusted|yosys|all]" >&2; exit 2 ;;
esac
here=$(cd "$(dirname "$0")" && pwd)
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
need() { command -v "$1" >/dev/null || { echo "Missing $1. See LINUX.md" >&2; exit 1; }; }
need git
if [[ $mode == all || $mode == upstream || $mode == adjusted ]]; then
  need verilator; need g++; need make; verilator --version
fi
if [[ $mode == all || $mode == yosys ]]; then
  need yosys; yosys -V
  yosys -Q -m slang -p 'help read_slang' | grep 'read_slang' >/dev/null
fi
run=$(mktemp -d "${TMPDIR:-/tmp}/servas.XXXXXXXX")
echo "Run directory: $run"
mkdir -p "$run/repositories" "$run/benchmarks_1to1"
bench="$run/benchmarks_1to1/servas"
mkdir "$bench"
(cd "$here" && tar cf - *.sv *.sh */*.sh design_compiler/*.vhd design_compiler/*.sv design_compiler/*.tcl) | tar xf - -C "$bench"
rtl="$run/repositories/servas"
git clone --quiet --no-checkout https://github.com/isec-tugraz/servas.git "$rtl"
(
  cd "$rtl"
  git checkout -q --detach 0354efcfa5bf582ae329d71bdbf27f0b952693fd
  git submodule update --init hardware/cva6
  cd hardware/cva6
  test "$(git rev-parse HEAD)" = a7ad3ec195bdf2930504a70e11448b6bc36d731d
  git apply --index ../../patches/cva6-0001-Add-SERVAS-support.patch
  test "$(git write-tree)" = bef80dc75739a75c611b392d7348a59f82db5f62
  git -c user.name=Reproduction -c user.email=local@example.invalid commit -qm "Apply published Servas patch in temporary checkout"
  git submodule update --init src/axi src/common_cells src/fpga-support src/fpu src/riscv-dbg src/tech_cells_generic
  cd src/fpu
  git submodule update --init
)
cd "$bench"
for variant in upstream adjusted; do
  [[ $mode == all || $mode == "$variant" ]] || continue
  log="verilator/$variant.log"
  rc=0
  bash verilator/run_verilator.sh "$variant" >"$log" 2>&1 || rc=$?
  tail -18 "$log"
  if [[ $variant == upstream ]]; then
    if [[ $rc == 0 ]] || ! grep -Fxq '[SUMMARY] 0/6 cases passed' "$log" || ! grep -Fq '[VERDICT] FAIL:' "$log"; then
      echo "Unexpected upstream result. Review $log" >&2
      exit 1
    fi
    echo 'Reproduced the upstream failure (0/6).'
  else
    test "$rc" = 0
    grep -Fxq '[SUMMARY] 6/6 cases passed' "$log"
  fi
done
if [[ $mode == all || $mode == yosys ]]; then
  bash yosys/run_yosys.sh
fi
(cd "$rtl/hardware/cva6" && git diff --quiet HEAD -- src include fpga/src/memsec)
echo "Outputs: $bench"
