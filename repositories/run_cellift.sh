#!/usr/bin/env bash
# Open-source simulation and generic synthesis. Preserve existing checkouts.
set -euo pipefail
cd "$(dirname "$0")"
checkout_cellift_dependency() {
  if [[ ! -d "$1" ]]; then
    git clone --no-checkout --filter=blob:none "$2" "$1"
    (cd "$1" && git checkout --detach "$3")
  fi
  if [[ "$(cd "$1" && git rev-parse HEAD)" != "$3" ]]; then
    echo "Expected $1 revision $3. Existing checkout left unchanged." >&2
    exit 1
  fi
}
checkout_cellift_dependency opentitan https://github.com/lowRISC/opentitan.git 269ce1b32e36d617ccc62d9e7a71494f6f8fb52b
checkout_cellift_dependency cellift https://github.com/comsec-group/cellift-yosys.git b38af3a24cc2c57451fe353dce6af4aaa1383afd
if [[ ! -x cellift/yosys ]]; then
  echo "Build cellift/yosys using the fork's build instructions, then rerun." >&2
  exit 1
fi
bash ../benchmarks_1to1/cellift/yosys/run_yosys.sh
bash ../benchmarks_1to1/cellift/verilator/run_verilator.sh
