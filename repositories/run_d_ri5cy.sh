#!/usr/bin/env bash
# Reproduce the directed core tests for Palmiero et al., HPEC 2018.
set -euo pipefail
cd "$(dirname "$0")"
rev=9c5e037716713c77beb9b4bbc3cac693bfa55c71
if [ ! -d d-ri5cy ]; then
  git clone --no-checkout https://github.com/sld-columbia/riscv-dift.git d-ri5cy
  (cd d-ri5cy && git checkout --detach "$rev")
fi
if [ "$(cd d-ri5cy && git rev-parse HEAD)" != "$rev" ]; then
  echo "Expected riscv-dift revision $rev. Existing checkout left unchanged." >&2
  exit 1
fi
exec bash ../benchmarks_1to1/d_ri5cy/verilator/run_verilator.sh
