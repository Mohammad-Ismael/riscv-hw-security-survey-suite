#!/usr/bin/env bash
# Fetch the tested revision only for a new checkout. Preserve existing trees.
set -euo pipefail
cd "$(dirname "$0")"
if [ ! -d opentitan ]; then
  git clone --no-checkout --filter=blob:none https://github.com/lowRISC/opentitan.git opentitan
  (cd opentitan && git checkout --detach 269ce1b32e36d617ccc62d9e7a71494f6f8fb52b)
fi
bash ../benchmarks_1to1/opentitan/verilator/run_verilator.sh
bash ../benchmarks_1to1/opentitan/dpe/run_verilator.sh
