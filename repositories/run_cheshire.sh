#!/usr/bin/env bash
# Reproduce isolated CVA6 permission checks using Cheshire dependencies.
set -euo pipefail
cd "$(dirname "$0")"
rev=6c6dd5e834347f72c7be31cd6c41021ec293c5b9
if [ ! -d cheshire/repo ]; then
  git clone --no-checkout https://github.com/pulp-platform/cheshire.git cheshire/repo
  (cd cheshire/repo && git checkout --detach "$rev")
fi
if [ "$(cd cheshire/repo && git rev-parse HEAD)" != "$rev" ]; then
  echo "Expected Cheshire $rev. Existing checkout left unchanged." >&2
  exit 1
fi
if [ ! -d cheshire/repo/.bender/git/checkouts ]; then
  (cd cheshire/repo && bender checkout)
fi
exec bash ../benchmarks_1to1/cheshire/pmp/run_verilator.sh
