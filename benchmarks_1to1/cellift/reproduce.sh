#!/usr/bin/env bash
set -euo pipefail
mode=${1:-all}
case "$mode" in
  all|setup|yosys|verilator) ;;
  *) echo "Usage: bash reproduce.sh [setup|yosys|verilator|all]" >&2; exit 2 ;;
esac
here=$(cd "$(dirname "$0")" && pwd)
for tool in git g++ make bison flex python3; do
  command -v "$tool" >/dev/null || { echo "Missing $tool. See LINUX.md" >&2; exit 1; }
done
run=$(mktemp -d "$HOME/cellift.XXXXXXXX")
echo "Run directory: $run"
bench="$run/benchmarks_1to1/cellift"
mkdir -p "$bench" "$run/repositories"
(cd "$here" && tar cf - *.sv *.sh */*.sh) | tar xf - -C "$bench"
fetch_revision() (
  git init -q "$run/repositories/$1"
  cd "$run/repositories/$1"
  git remote add origin "$2"
  git fetch --depth=1 origin "$3"
  git checkout -q --detach "$3"
  git rev-parse HEAD
)
fetch_revision opentitan https://github.com/lowRISC/opentitan.git 269ce1b32e36d617ccc62d9e7a71494f6f8fb52b
fetch_revision cellift https://github.com/comsec-group/cellift-yosys.git b38af3a24cc2c57451fe353dce6af4aaa1383afd
(
  cd "$run/repositories/cellift"
  git submodule update --init libs/cxxopts
  echo 'Building the CellIFT Yosys fork'
  printf '%s\n' 'CONFIG := gcc' 'LIBS += -ldl' > Makefile.conf
  make -j"${JOBS:-4}" ENABLE_PLUGINS=0 ENABLE_ABC=0 ENABLE_TCL=0 ENABLE_READLINE=0 OPT_LEVEL="-O0 -g0" yosys > "$run/build.log" 2>&1 || { tail -25 "$run/build.log"; exit 1; }
  LD_LIBRARY_PATH="$HOME/toolchains/gcc-13/lib64:${LD_LIBRARY_PATH:-}" ./yosys -V
)
cd "$bench"
if [[ $mode != setup ]]; then
  export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
  yosys -V
  bash yosys/run_yosys.sh >yosys/console.log 2>&1 || { tail -30 yosys/console.log; exit 1; }
  grep -E '^ +[0-9]+ cells$|^Found and reported' yosys/yosys.log
fi
if [[ $mode == all || $mode == verilator ]]; then
  ulimit -c 0
  rc=0
  bash verilator/run_verilator.sh >verilator/run.log 2>&1 || rc=$?
  tail -16 verilator/run.log
  if [[ $rc == 0 ]] || ! grep -Fxq 'Trials=97 stores=388 mismatches=10' verilator/run.log || ! grep -Fq 'Dependency mismatch' verilator/run.log; then
    echo 'Unexpected simulation outcome. Inspect verilator/run.log.' >&2
    exit 1
  fi
  echo 'Reproduced the strict test failure. Ten masks differed.'
fi
echo "Outputs: $bench"
