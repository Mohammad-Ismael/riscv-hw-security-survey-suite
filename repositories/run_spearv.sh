#!/usr/bin/env bash
# Reproduce the modified CVA6 test without running licensed tools.
set -euo pipefail
cd "$(dirname "$0")"
dir=spearv/repo/cva6_https
rev=19eaf312051db59453a0b30df04504cfab820ba3
if [ ! -d "$dir" ]; then
  git clone --no-checkout https://github.com/davidschrammel/cva6.git "$dir"
  (cd "$dir" && git checkout --detach "$rev" &&
    git -c url.https://github.com/.insteadOf=git@github.com: submodule update --init --recursive -- src)
fi
if [ "$(cd "$dir" && git rev-parse HEAD)" != "$rev" ]; then
  echo "Expected SPEAR-V CVA6 $rev. Existing checkout left unchanged." >&2
  exit 1
fi
exec bash ../benchmarks_1to1/spearv/verilator/run_verilator.sh
